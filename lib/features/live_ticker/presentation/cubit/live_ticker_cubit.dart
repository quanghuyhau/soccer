import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/realtime/realtime_connection_state.dart';
import '../../../../core/ui/base_cubit.dart';
import '../../domain/entities/ticker_entity.dart';
import '../../domain/repositories/live_ticker_repository.dart';
import 'live_ticker_state.dart';

// Cubit quản lý vòng đời WebSocket, chuyển tab bảng giá, sắp xếp và cập nhật UI.
// Dùng @injectable (factory) để mỗi lần mở màn hình tạo mới 1 Cubit, thoát màn tự close().
//
// Cơ chế chống giật lag (Batching / Throttle):
// Thay vì mỗi gói tin từ Binance về là gọi safeEmit() ngay (30-500 lần/giây),
// Cubit gom tất cả cập nhật vào `_pendingTickers` và chỉ đẩy ra UI mỗi 250ms/lần
// (tối đa 4 lần rebuild/giây -> cuộn siêu mượt, tiết kiệm CPU/pin).
@injectable
class LiveTickerCubit extends BaseCubit<LiveTickerState, LiveTickerEffect> {
  LiveTickerCubit(LiveTickerRepository repository)
      : this.withFlushInterval(
          repository,
          flushInterval: const Duration(milliseconds: 250),
        );

  @visibleForTesting
  LiveTickerCubit.withFlushInterval(
    this._repository, {
    required Duration flushInterval,
  })  : _flushInterval = flushInterval,
        super(LiveTickerState.initial()) {
    // Đăng ký nghe 3 luồng dữ liệu từ Repository ngay khi Cubit được tạo.
    _stateSub = _repository.connectionStates.listen(_onConnectionState);
    _tickerSub = _repository.tickerUpdates.listen(_onTickerUpdate);
    _logSub = _repository.eventLogs.listen(_onEventLog);

    // Bộ đếm nhịp gom gói tin đẩy lên UI (chống giật lag).
    _flushTimer = Timer.periodic(_flushInterval, (_) => _flushPendingTickers());
  }

  static const int _maxEventLogs = 30; // Chỉ giữ tối đa 30 dòng log để nhẹ RAM

  final LiveTickerRepository _repository;
  final Duration _flushInterval;

  // Bộ đệm gom các gói tin đến trong khoảng `_flushInterval` (250ms).
  final Map<String, TickerEntity> _pendingTickers = <String, TickerEntity>{};
  int _pendingMessageCount = 0;
  DateTime? _pendingLastUpdatedAt;

  Timer? _flushTimer;
  StreamSubscription<RealtimeConnectionState>? _stateSub;
  StreamSubscription<TickerEntity>? _tickerSub;
  StreamSubscription<RealtimeEventLog>? _logSub;
  bool _wasConnectedBeforePause = false;

  // Bước 1: Mở kết nối WebSocket và đăng ký nhận dữ liệu cho bảng đang chọn.
  Future<void> start() async {
    await _repository.connect(state.subscribedSymbols.toList());
  }

  // Đổi tab bảng giá (vd Top 15 -> DeFi): giữ lại dữ liệu mã trùng nhau,
  // đồng thời gửi UNSUBSCRIBE mã cũ và SUBSCRIBE mã mới mà không cần đóng socket.
  Future<void> selectBoard(MarketBoardTab board) async {
    if (board == state.activeBoard) return;

    final nextSymbols = board.symbols.toSet();
    // Xóa các gói tin đang chờ trong bộ đệm của tab cũ để tránh nhảy nhầm sang tab mới.
    _pendingTickers.removeWhere((symbol, _) => !nextSymbols.contains(symbol));

    final retainedTickers = <String, TickerEntity>{
      for (final entry in state.tickers.entries)
        if (nextSymbols.contains(entry.key)) entry.key: entry.value,
    };

    safeEmit(
      state.copyWith(
        activeBoard: board,
        subscribedSymbols: nextSymbols,
        tickers: retainedTickers,
      ),
    );

    if (state.connectionState != RealtimeConnectionState.disconnected) {
      await _repository.connect(board.symbols);
    }
  }

  // Đổi thứ tự sắp xếp ngay trên dữ liệu đang có trong RAM.
  void changeSort(TickerSortOrder order) {
    if (order == state.sortOrder) return;
    safeEmit(state.copyWith(sortOrder: order));
  }

  // Bật / tắt kết nối thủ công (nút biểu tượng đám mây trên thanh tiêu đề).
  Future<void> toggleConnection() async {
    if (state.connectionState == RealtimeConnectionState.disconnected) {
      await start();
    } else {
      await _repository.disconnect();
    }
  }

  // Bật / tắt theo dõi từng mã lẻ (gửi SUBSCRIBE hoặc UNSUBSCRIBE động).
  void toggleSymbol(String symbol) {
    final normalized = symbol.toUpperCase();
    final updatedSet = Set<String>.from(state.subscribedSymbols);
    final updatedTickers = Map<String, TickerEntity>.from(state.tickers);

    if (updatedSet.contains(normalized)) {
      updatedSet.remove(normalized);
      updatedTickers.remove(normalized);
      _pendingTickers.remove(normalized);
      _repository.unsubscribe([normalized]);
    } else {
      updatedSet.add(normalized);
      _repository.subscribe([normalized]);
    }

    safeEmit(
      state.copyWith(
        subscribedSymbols: updatedSet,
        tickers: updatedTickers,
      ),
    );
  }

  // Khi user ẩn app xuống nền -> chủ động ngắt WebSocket để tiết kiệm pin.
  Future<void> onAppPaused() async {
    _wasConnectedBeforePause =
        state.connectionState != RealtimeConnectionState.disconnected;
    if (_wasConnectedBeforePause) {
      _pendingTickers.clear();
      _pendingMessageCount = 0;
      await _repository.disconnect();
    }
  }

  // Khi user mở lại app -> tự động kết nối lại nếu trước đó đang kết nối.
  Future<void> onAppResumed() async {
    if (_wasConnectedBeforePause &&
        state.connectionState == RealtimeConnectionState.disconnected) {
      _wasConnectedBeforePause = false;
      await start();
    }
  }

  void clearLogs() {
    safeEmit(state.copyWith(eventLogs: const []));
  }

  void _onConnectionState(RealtimeConnectionState next) {
    safeEmit(state.copyWith(connectionState: next));
  }

  // Không emit ngay lập tức! Chỉ ghi đè bản mới nhất của mã đó vào `_pendingTickers`.
  // Nếu trong 250ms mã BTC nhận 5 gói tin liên tiếp, UI chỉ cần vẽ lại 1 lần với giá mới nhất.
  void _onTickerUpdate(TickerEntity ticker) {
    if (!state.subscribedSymbols.contains(ticker.symbol)) return;
    _pendingTickers[ticker.symbol] = ticker;
    _pendingMessageCount++;
    _pendingLastUpdatedAt = ticker.updatedAt;
  }

  // Xả toàn bộ bộ đệm ra UI mỗi 250ms một lần duy nhất (chống tụt FPS).
  void _flushPendingTickers() {
    if (isClosed || _pendingTickers.isEmpty) return;

    final mergedTickers = Map<String, TickerEntity>.from(state.tickers)
      ..addAll(_pendingTickers);
    final addedCount = _pendingMessageCount;
    final latestTime = _pendingLastUpdatedAt;

    _pendingTickers.clear();
    _pendingMessageCount = 0;

    safeEmit(
      state.copyWith(
        tickers: mergedTickers,
        totalMessagesReceived: state.totalMessagesReceived + addedCount,
        lastUpdatedAt: latestTime,
      ),
    );
  }

  void _onEventLog(RealtimeEventLog entry) {
    final updatedLogs = [entry, ...state.eventLogs];
    if (updatedLogs.length > _maxEventLogs) {
      updatedLogs.removeRange(_maxEventLogs, updatedLogs.length);
    }
    safeEmit(state.copyWith(eventLogs: updatedLogs));
  }

  // QUAN TRỌNG: Khi thoát màn hình, bắt buộc hủy timer gom gói, hủy tất cả
  // StreamSubscription và đóng WebSocket để tránh rò rỉ bộ nhớ (memory leak).
  @override
  Future<void> close() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    _pendingTickers.clear();
    await _stateSub?.cancel();
    await _tickerSub?.cancel();
    await _logSub?.cancel();
    await _repository.disconnect();
    return super.close();
  }
}
