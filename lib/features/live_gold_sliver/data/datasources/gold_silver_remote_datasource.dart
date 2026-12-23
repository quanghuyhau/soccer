import 'dart:async';
import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../core/logging/app_log.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../models/paxg_ticker_model.dart';

abstract interface class GoldSilverRemoteDataSource {
  Stream<RealtimeConnectionState> get connectionStates;
  RealtimeConnectionState get currentConnectionState;
  Stream<PaxgStreamEvent> get eventStream;

  Future<void> connect();
  Future<void> disconnect();
  Future<void> dispose();
}

// Tái sử dụng RealtimeClient từ tầng Core để nối tới Binance Combined Stream.
// Có cờ `_isActive` để chỉ gửi SUBSCRIBE PAXG khi user đang ở màn Vàng & Bạc.
@LazySingleton(as: GoldSilverRemoteDataSource)
class GoldSilverRemoteDataSourceImpl implements GoldSilverRemoteDataSource {
  GoldSilverRemoteDataSourceImpl(this._client) {
    _stateSub = _client.connectionStates.listen(_onConnectionStateChanged);
    _messageSub = _client.messages.listen(_onRawMessage);
  }

  static final _log = AppLog.withTag('GoldSilverDS');
  static final Uri _binanceWsUri =
  Uri.parse('wss://stream.binance.com:9443/stream');
  static const List<String> _goldStreams = [
    'paxgusdt@miniTicker',
    'paxgusdt@depth5@1000ms',
  ];

  final RealtimeClient _client;
  final StreamController<PaxgStreamEvent> _eventController =
  StreamController<PaxgStreamEvent>.broadcast();

  StreamSubscription<RealtimeConnectionState>? _stateSub;
  StreamSubscription<String>? _messageSub;
  bool _isActive = false; // Chỉ subscribe PAXG khi màn Vàng & Bạc đang mở
  int _requestId = 100;

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _client.connectionStates;

  @override
  RealtimeConnectionState get currentConnectionState => _client.currentState;

  @override
  Stream<PaxgStreamEvent> get eventStream => _eventController.stream;

  @override
  Future<void> connect() async {
    _isActive = true;
    if (_client.currentState == RealtimeConnectionState.connected) {
      _sendFrame('SUBSCRIBE');
      return;
    }
    await _client.connect(_binanceWsUri);
  }

  @override
  Future<void> disconnect() async {
    _isActive = false;
    if (_client.currentState == RealtimeConnectionState.connected) {
      _sendFrame('UNSUBSCRIBE');
    }
    await _client.disconnect();
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await _stateSub?.cancel();
    await _messageSub?.cancel();
    await _eventController.close();
  }

  // Mỗi lần socket nối thành công (kể cả sau khi rớt mạng tự nối lại),
  // tự động gửi lại SUBSCRIBE để bảng giá vàng chạy tiếp.
  void _onConnectionStateChanged(RealtimeConnectionState state) {
    if (state == RealtimeConnectionState.connected && _isActive) {
      _sendFrame('SUBSCRIBE');
    }
  }

  void _sendFrame(String method) {
    _client.sendJson({
      'method': method,
      'params': _goldStreams,
      'id': _requestId++,
    });
  }

  // Parse JSON phòng thủ: bọc try/catch để 1 gói lỗi không làm sập stream.
  void _onRawMessage(String raw) {
    if (!_isActive || _eventController.isClosed) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      // Bỏ qua gói phản hồi ACK: {"result": null, "id": 100}
      if (decoded.containsKey('result') && decoded.containsKey('id')) return;

      final streamName = decoded['stream'] as String?;
      final data = decoded['data'];
      if (streamName == null || data is! Map<String, dynamic>) return;
      if (!streamName.startsWith('paxgusdt@')) return;

      if (streamName.contains('miniTicker')) {
        final ticker = PaxgTickerModel.tryFromJson(data);
        if (ticker != null) _eventController.add(ticker);
      } else if (streamName.contains('depth5')) {
        final depth = PaxgDepthModel.tryFromJson(data);
        if (depth != null) _eventController.add(depth);
      }
    } catch (error) {
      _log.w(() => 'Bỏ qua gói JSON không hợp lệ', error: error);
    }
  }
}