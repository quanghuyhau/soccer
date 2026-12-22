import 'dart:async';
import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../core/logging/app_log.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/ticker_entity.dart';
import '../models/binance_mini_ticker_model.dart';

abstract interface class BinanceTickerRemoteDataSource {
  Stream<RealtimeConnectionState> get connectionStates;
  RealtimeConnectionState get currentConnectionState;
  Stream<BinanceStreamEvent> get eventStream;
  Stream<RealtimeEventLog> get eventLogs;

  Future<void> connect(List<String> symbols);
  void subscribe(List<String> symbols);
  void unsubscribe(List<String> symbols);
  Future<void> disconnect();
  Future<void> dispose();
}

// DataSource làm việc trực tiếp với Binance Combined WebSocket:
// - URL `/stream` bọc mọi gói tin trong dạng {"stream": "btcusdt@...", "data": {...}}
//   nhờ vậy ta biết chính xác gói sổ lệnh depth5 thuộc về mã coin nào.
// - Quản lý gửi khung JSON SUBSCRIBE / UNSUBSCRIBE khi đổi tab hoặc khi tự nối lại.
@LazySingleton(as: BinanceTickerRemoteDataSource)
class BinanceTickerRemoteDataSourceImpl
    implements BinanceTickerRemoteDataSource {
  BinanceTickerRemoteDataSourceImpl(this._client) {
    // Nghe trạng thái kết nối và dữ liệu thô từ tầng Core RealtimeClient.
    _stateSub = _client.connectionStates.listen(_onConnectionStateChanged);
    _messageSub = _client.messages.listen(_onRawMessage);
  }

  static final _log = AppLog.withTag('BinanceTickerDS');
  static final Uri _binanceWsUri =
      Uri.parse('wss://stream.binance.com:9443/stream');

  final RealtimeClient _client;
  final Set<String> _activeSymbols = <String>{}; // Tập các mã đang cần theo dõi
  final StreamController<BinanceStreamEvent> _eventController =
      StreamController<BinanceStreamEvent>.broadcast();
  final StreamController<RealtimeEventLog> _eventLogController =
      StreamController<RealtimeEventLog>.broadcast();

  StreamSubscription<RealtimeConnectionState>? _stateSub;
  StreamSubscription<String>? _messageSub;
  int _requestId = 1; // ID tăng dần cho mỗi gói SUBSCRIBE / UNSUBSCRIBE gửi lên Binance

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _client.connectionStates;

  @override
  RealtimeConnectionState get currentConnectionState => _client.currentState;

  @override
  Stream<BinanceStreamEvent> get eventStream => _eventController.stream;

  @override
  Stream<RealtimeEventLog> get eventLogs => _eventLogController.stream;

  @override
  Future<void> connect(List<String> symbols) async {
    final nextSymbols = symbols.map((s) => s.toUpperCase()).toSet();

    // Nếu socket ĐANG mở sẵn (vd user vừa đổi tab Bảng Top 15 -> Bảng DeFi):
    // Không cần đóng/mở lại socket, chỉ gửi UNSUBSCRIBE mã cũ và SUBSCRIBE mã mới!
    if (_client.currentState == RealtimeConnectionState.connected) {
      final toRemove = _activeSymbols.difference(nextSymbols).toList();
      final toAdd = nextSymbols.difference(_activeSymbols).toList();
      if (toRemove.isNotEmpty) {
        _activeSymbols.removeAll(toRemove);
        _sendSubscriptionFrame('UNSUBSCRIBE', toRemove);
      }
      if (toAdd.isNotEmpty) {
        _activeSymbols.addAll(toAdd);
        _sendSubscriptionFrame('SUBSCRIBE', toAdd);
      }
      return;
    }

    // Nếu chưa kết nối -> lưu danh sách mã cần đăng ký rồi mở kết nối WebSocket.
    // Ngay khi trạng thái chuyển sang `connected`, _onConnectionStateChanged sẽ tự gửi SUBSCRIBE.
    _activeSymbols
      ..clear()
      ..addAll(nextSymbols);

    _pushLog('CONNECT', 'Mở kết nối tới ${_binanceWsUri.host}/stream...');
    await _client.connect(_binanceWsUri);
  }

  @override
  void subscribe(List<String> symbols) {
    final normalized = symbols.map((s) => s.toUpperCase()).toList();
    final newlyAdded = normalized.where(_activeSymbols.add).toList();
    if (newlyAdded.isEmpty) return;

    if (_client.currentState == RealtimeConnectionState.connected) {
      _sendSubscriptionFrame('SUBSCRIBE', newlyAdded);
    }
  }

  @override
  void unsubscribe(List<String> symbols) {
    final normalized = symbols.map((s) => s.toUpperCase()).toList();
    final removed = normalized.where(_activeSymbols.remove).toList();
    if (removed.isEmpty) return;

    if (_client.currentState == RealtimeConnectionState.connected) {
      _sendSubscriptionFrame('UNSUBSCRIBE', removed);
    }
  }

  @override
  Future<void> disconnect() async {
    _pushLog('CLOSE', 'Đóng kết nối chủ động');
    await _client.disconnect();
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await _stateSub?.cancel();
    await _messageSub?.cancel();
    await _eventController.close();
    await _eventLogController.close();
  }

  // Phản ứng theo từng trạng thái kết nối từ Core RealtimeClient.
  void _onConnectionStateChanged(RealtimeConnectionState state) {
    switch (state) {
      case RealtimeConnectionState.connecting:
        _pushLog('STATE', 'Đang bắt tay WebSocket (Handshake)...');
      case RealtimeConnectionState.connected:
        // Mỗi lần kết nối thành công (kể cả sau khi rớt mạng tự nối lại),
        // bắt buộc gửi lại SUBSCRIBE để Binance tiếp tục đẩy dữ liệu.
        _pushLog('OPEN', 'Kết nối thành công! Gửi SUBSCRIBE miniTicker + depth5');
        if (_activeSymbols.isNotEmpty) {
          _sendSubscriptionFrame('SUBSCRIBE', _activeSymbols.toList());
        }
      case RealtimeConnectionState.reconnecting:
        _pushLog('RETRY', 'Mất kết nối — đang chờ tự động nối lại...');
      case RealtimeConnectionState.disconnected:
        _pushLog('CLOSED', 'Đã ngắt kết nối');
    }
  }

  // Đóng gói JSON theo chuẩn Binance và gửi qua WebSocket.
  // Mỗi mã đăng ký 2 kênh: @miniTicker (giá khớp) và @depth5@1000ms (sổ lệnh Mua/Bán).
  void _sendSubscriptionFrame(String method, List<String> symbols) {
    if (symbols.isEmpty) return;
    final params = <String>[];
    for (final s in symbols) {
      final lower = s.toLowerCase();
      params
        ..add('$lower@miniTicker')
        ..add('$lower@depth5@1000ms');
    }
    final payload = <String, dynamic>{
      'method': method,
      'params': params,
      'id': _requestId++,
    };
    final sent = _client.sendJson(payload);
    if (sent) {
      _pushLog(method, '${symbols.length} mã (${params.length} stream)');
    }
  }

  // Nhận chuỗi JSON thô từ Server, phân loại rồi đẩy vào _eventController.
  void _onRawMessage(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      // Bỏ qua gói phản hồi xác nhận SUBSCRIBE/UNSUBSCRIBE: {"result": null, "id": 1}
      if (decoded.containsKey('result') && decoded.containsKey('id')) {
        _pushLog('ACK', 'Server xác nhận yêu cầu #${decoded['id']}');
        return;
      }

      // Bóc lớp vỏ Combined Stream: {"stream": "btcusdt@depth5@1000ms", "data": {...}}
      final streamName = decoded['stream'] as String?;
      final data = decoded['data'];
      if (streamName != null && data is Map<String, dynamic>) {
        _dispatchCombinedPayload(streamName, data);
        return;
      }

      // Dự phòng trường hợp nhận trực tiếp gói miniTicker không có lớp vỏ.
      final ticker = BinanceMiniTickerModel.tryFromJson(decoded);
      if (ticker != null && !_eventController.isClosed) {
        _eventController.add(ticker);
      }
    } catch (error) {
      // Không để 1 gói tin lỗi làm sập toàn bộ luồng WebSocket.
      _log.w(() => 'Malformed WebSocket payload ignored', error: error);
    }
  }

  // Dựa vào tên stream (vd "btcusdt@depth5@1000ms") để tách mã coin và loại dữ liệu.
  void _dispatchCombinedPayload(String streamName, Map<String, dynamic> data) {
    if (_eventController.isClosed) return;

    final atIndex = streamName.indexOf('@');
    if (atIndex <= 0) return;

    final symbol = streamName.substring(0, atIndex).toUpperCase();
    final channel = streamName.substring(atIndex + 1);

    if (channel.startsWith('miniTicker')) {
      final ticker = BinanceMiniTickerModel.tryFromJson(data);
      if (ticker != null) {
        _eventController.add(ticker);
      }
    } else if (channel.startsWith('depth5')) {
      final depth = BinanceDepthModel.tryFromJson(symbol, data);
      if (depth != null) {
        _eventController.add(depth);
      }
    }
  }

  void _pushLog(String tag, String message) {
    if (_eventLogController.isClosed) return;
    _eventLogController.add(
      RealtimeEventLog(
        timestamp: DateTime.now(),
        tag: tag,
        message: message,
      ),
    );
  }
}
