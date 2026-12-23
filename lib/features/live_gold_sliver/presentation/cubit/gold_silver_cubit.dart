import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/realtime/realtime_connection_state.dart';
import '../../../../core/ui/base_cubit.dart';
import '../../domain/entities/metal_quote_entity.dart';
import '../../domain/repositories/gold_silver_repository.dart';
import 'gold_silver_state.dart';

// @injectable (factory): mỗi lần mở màn hình tạo mới 1 Cubit, thoát màn tự close().
@injectable
class GoldSilverCubit extends BaseCubit<GoldSilverState, GoldSilverEffect> {
  GoldSilverCubit(this._repository) : super(GoldSilverState.initial()) {
    _stateSub = _repository.connectionStates.listen(_onConnectionState);
    _quotesSub = _repository.quotesStream.listen(_onQuotesReceived);

    // Chống giật lag: gom dữ liệu vào bộ đệm và chỉ đẩy ra UI mỗi 250ms/lần.
    _flushTimer = Timer.periodic(
      const Duration(milliseconds: 250),
          (_) => _flushPendingQuotes(),
    );
  }

  final GoldSilverRepository _repository;

  StreamSubscription<RealtimeConnectionState>? _stateSub;
  StreamSubscription<List<MetalQuoteEntity>>? _quotesSub;
  Timer? _flushTimer;

  // Bộ đệm lưu nhịp giá mới nhất trong khoảng 250ms.
  List<MetalQuoteEntity>? _pendingQuotes;
  int _pendingTickCount = 0;
  bool _wasConnectedBeforePause = false;

  // Mở kết nối WebSocket ngay khi vào màn hình.
  Future<void> start() => _repository.connect();

  // Bật / tắt kết nối thủ công để tự test trạng thái mất mạng & khóa đặt lệnh.
  Future<void> toggleConnection() async {
    if (state.connectionState == RealtimeConnectionState.disconnected) {
      await start();
    } else {
      await _repository.disconnect();
    }
  }

  // Bấm vào 1 dòng vàng/bạc để xem báo giá chốt lệnh.
  void selectQuote(MetalQuoteEntity quote) {
    if (!state.canTrade) return;
    sendEffect(GoldSilverQuoteSelectedEffect(quote));
  }

  // Khi app xuống nền -> ngắt socket tiết kiệm pin.
  Future<void> onAppPaused() async {
    _wasConnectedBeforePause =
        state.connectionState != RealtimeConnectionState.disconnected;
    if (_wasConnectedBeforePause) {
      _pendingQuotes = null;
      _pendingTickCount = 0;
      await _repository.disconnect();
    }
  }

  // Khi mở lại app -> tự nối lại nếu trước đó đang kết nối.
  Future<void> onAppResumed() async {
    if (_wasConnectedBeforePause &&
        state.connectionState == RealtimeConnectionState.disconnected) {
      _wasConnectedBeforePause = false;
      await start();
    }
  }

  void _onConnectionState(RealtimeConnectionState next) {
    safeEmit(state.copyWith(connectionState: next));
  }

  // Nhận dữ liệu mới -> chỉ lưu tạm vào bộ đệm, không emit ngay lập tức.
  void _onQuotesReceived(List<MetalQuoteEntity> quotes) {
    _pendingQuotes = quotes;
    _pendingTickCount++;
  }

  // Xả bộ đệm ra UI 250ms/lần -> tối đa 4 lần rebuild/giây.
  void _flushPendingQuotes() {
    final quotes = _pendingQuotes;
    if (isClosed || quotes == null) return;

    final addedTicks = _pendingTickCount;
    _pendingQuotes = null;
    _pendingTickCount = 0;

    safeEmit(
      state.copyWith(
        quotes: quotes,
        totalTicks: state.totalTicks + addedTicks,
        lastUpdatedAt: quotes.isNotEmpty ? quotes.first.updatedAt : DateTime.now(),
      ),
    );
  }

  // Kết thúc phiên khi thoát màn: hủy timer, hủy stream và đóng socket.
  @override
  Future<void> close() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    _pendingQuotes = null;
    await _stateSub?.cancel();
    await _quotesSub?.cancel();
    await _repository.disconnect();
    return super.close();
  }
}