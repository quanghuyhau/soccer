import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/data_resetter.dart';
import '../logging/app_log.dart';
import 'realtime_connection_state.dart';

// Lớp bọc (wrapper) cho WebSocket gốc của dart:io để có thể giả lập (mock)
// khi viết Unit Test mà không cần mở kết nối mạng thật.
abstract interface class RealtimeSocket {
  Stream<dynamic> get stream;
  void add(String data);
  Future<void> close([int? code, String? reason]);
}

class _IoRealtimeSocket implements RealtimeSocket {
  _IoRealtimeSocket(this._socket);

  final WebSocket _socket;

  @override
  Stream<dynamic> get stream => _socket;

  @override
  void add(String data) => _socket.add(data);

  @override
  Future<void> close([int? code, String? reason]) => _socket.close(code, reason);
}

// Hàm factory tạo kết nối socket (mặc định dùng WebSocket.connect).
typedef RealtimeSocketConnector = Future<RealtimeSocket> Function(
  Uri uri, {
  Duration pingInterval,
  Duration connectTimeout,
});

// Cửa duy nhất quản lý WebSocket của toàn app (tương tự ApiClient của HTTP).
// Đảm bảo: chỉ dùng wss://, tự ping/pong giữ kết nối, tự nối lại khi rớt mạng,
// và cài DataResetter để tự ngắt kết nối ngay khi người dùng đăng xuất / hết phiên.
abstract interface class RealtimeClient implements DataResetter {
  // Luồng (Stream) các tin nhắn dạng chuỗi text nhận được từ Server.
  Stream<String> get messages;

  // Luồng thông báo mỗi khi trạng thái kết nối thay đổi.
  Stream<RealtimeConnectionState> get connectionStates;

  // Trạng thái kết nối hiện tại.
  RealtimeConnectionState get currentState;

  // Mở kết nối WebSocket tới địa chỉ wss://.
  Future<void> connect(Uri uri);

  // Gửi chuỗi text lên Server (trả true nếu gửi thành công).
  bool send(String payload);

  // Chuyển Map thành JSON string rồi gửi lên Server.
  bool sendJson(Map<String, dynamic> payload);

  // Chủ động đóng kết nối (sẽ hủy luôn lịch tự động nối lại).
  Future<void> disconnect();

  // Giải phóng toàn bộ stream và timer khi không dùng nữa.
  Future<void> dispose();
}

// Cài đặt mặc định của RealtimeClient dùng dart:io WebSocket.
class SocketRealtimeClient implements RealtimeClient {
  SocketRealtimeClient({
    RealtimeSocketConnector? connector,
    this.pingInterval = const Duration(seconds: 20),
    this.connectTimeout = const Duration(seconds: 10),
    this.initialReconnectDelay = const Duration(seconds: 1),
    this.maxReconnectDelay = const Duration(seconds: 30),
  }) : _connector = connector ?? _defaultConnector;

  static final _log = AppLog.withTag('RealtimeClient');

  final RealtimeSocketConnector _connector;
  final Duration pingInterval; // Chu kỳ gửi gói Ping kiểm tra mạng còn sống không
  final Duration connectTimeout; // Thời gian chờ tối đa khi bắt tay
  final Duration initialReconnectDelay; // Thời gian chờ nối lại lần đầu (1s)
  final Duration maxReconnectDelay; // Thời gian chờ nối lại tối đa (30s)

  // Broadcast stream cho phép nhiều nơi cùng lắng nghe (DataSource, Log, UI...).
  final StreamController<String> _messageController =
      StreamController<String>.broadcast();
  final StreamController<RealtimeConnectionState> _stateController =
      StreamController<RealtimeConnectionState>.broadcast();

  RealtimeSocket? _socket;
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _reconnectTimer;
  Uri? _activeUri;
  bool _manualDisconnect = false; // Đánh dấu user chủ động ngắt -> không auto-reconnect
  bool _isDisposed = false;
  int _reconnectAttempt = 0; // Đếm số lần đã thử nối lại để nhân đôi thời gian chờ

  RealtimeConnectionState _currentState = RealtimeConnectionState.disconnected;

  // Hàm mở WebSocket thật của Dart kèm cấu hình Ping định kỳ.
  static Future<RealtimeSocket> _defaultConnector(
    Uri uri, {
    Duration pingInterval = const Duration(seconds: 20),
    Duration connectTimeout = const Duration(seconds: 10),
  }) async {
    final socket = await WebSocket.connect(uri.toString()).timeout(connectTimeout);
    socket.pingInterval = pingInterval;
    return _IoRealtimeSocket(socket);
  }

  @override
  Stream<String> get messages => _messageController.stream;

  @override
  Stream<RealtimeConnectionState> get connectionStates =>
      _stateController.stream;

  @override
  RealtimeConnectionState get currentState => _currentState;

  @override
  Future<void> connect(Uri uri) async {
    if (_isDisposed) return;

    // Bắt buộc dùng wss:// (có mã hóa TLS) giống luật https:// ở AppConfig.
    if (uri.scheme != 'wss' || uri.host.isEmpty) {
      throw ArgumentError(
        'RealtimeClient only allows secure wss:// URLs, got: "$uri"',
      );
    }

    // Nếu đang kết nối đúng URL này rồi thì bỏ qua, tránh mở trùng 2 socket.
    if (_activeUri == uri &&
        (_currentState == RealtimeConnectionState.connected ||
            _currentState == RealtimeConnectionState.connecting)) {
      return;
    }

    _manualDisconnect = false;
    _activeUri = uri;
    _reconnectAttempt = 0;
    _cancelReconnectTimer();

    await _openSocket(uri, isReconnect: false);
  }

  @override
  bool send(String payload) {
    final socket = _socket;
    // Chỉ gửi được khi socket đang ở trạng thái connected.
    if (_isDisposed ||
        socket == null ||
        _currentState != RealtimeConnectionState.connected) {
      _log.w(() => 'Cannot send message while state is $_currentState');
      return false;
    }

    try {
      socket.add(payload);
      return true;
    } catch (error) {
      _log.e(() => 'Failed to send WebSocket frame', error: error);
      return false;
    }
  }

  @override
  bool sendJson(Map<String, dynamic> payload) => send(jsonEncode(payload));

  @override
  Future<void> disconnect() async {
    // Bật cờ chủ động ngắt để _handleUnexpectedDisconnect không tự nối lại.
    _manualDisconnect = true;
    _activeUri = null;
    _reconnectAttempt = 0;
    _cancelReconnectTimer();
    await _closeActiveSocket();
    _emitState(RealtimeConnectionState.disconnected);
    _log.i(() => 'Disconnected manually');
  }

  @override
  Future<void> reset() => disconnect();

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await disconnect();
    await _messageController.close();
    await _stateController.close();
  }

  // Thực hiện mở kết nối và đăng ký nghe dữ liệu từ socket.
  Future<void> _openSocket(Uri uri, {required bool isReconnect}) async {
    await _closeActiveSocket();
    if (_isDisposed || _manualDisconnect) return;

    _emitState(
      isReconnect
          ? RealtimeConnectionState.reconnecting
          : RealtimeConnectionState.connecting,
    );
    _log.i(() => '${isReconnect ? "Reconnecting" : "Connecting"} to ${uri.host}${uri.path}');

    try {
      final socket = await _connector(
        uri,
        pingInterval: pingInterval,
        connectTimeout: connectTimeout,
      );

      // Phòng trường hợp user bấm thoát màn hình ngay lúc đang chờ bắt tay.
      if (_isDisposed || _manualDisconnect || _activeUri != uri) {
        await socket.close();
        return;
      }

      _socket = socket;
      _reconnectAttempt = 0; // Kết nối lại thành công -> reset bộ đếm backoff
      _emitState(RealtimeConnectionState.connected);
      _log.i(() => 'Connected to ${uri.host}');

      // Bắt đầu nghe các gói tin Server đẩy về.
      _socketSubscription = socket.stream.listen(
        _handleIncoming,
        onError: (Object error) {
          // Rớt mạng / lỗi đường truyền -> kích hoạt tự nối lại.
          _log.w(() => 'WebSocket stream error', error: error);
          _handleUnexpectedDisconnect();
        },
        onDone: () {
          // Server chủ động đóng kết nối -> kích hoạt tự nối lại.
          _log.i(() => 'WebSocket stream closed by remote');
          _handleUnexpectedDisconnect();
        },
        cancelOnError: true,
      );
    } catch (error) {
      // Bắt tay thất bại (mất mạng, timeout...) -> chờ rồi thử lại.
      _log.w(() => 'WebSocket handshake failed', error: error);
      _handleUnexpectedDisconnect();
    }
  }

  // Chuyển dữ liệu thô (text hoặc binary UTF-8) ra stream messages.
  void _handleIncoming(dynamic data) {
    if (_isDisposed || _messageController.isClosed) return;
    if (data is String) {
      _messageController.add(data);
    } else if (data is List<int>) {
      _messageController.add(utf8.decode(data));
    }
  }

  // Xử lý mất kết nối ngoài ý muốn bằng thuật toán Exponential Backoff:
  // Chờ 1s -> 2s -> 4s -> 8s -> 16s -> tối đa 30s rồi tự mở lại socket.
  void _handleUnexpectedDisconnect() {
    if (_isDisposed || _manualDisconnect) return;

    final uri = _activeUri;
    if (uri == null) {
      _emitState(RealtimeConnectionState.disconnected);
      return;
    }

    _socket = null;
    _socketSubscription = null;
    _emitState(RealtimeConnectionState.reconnecting);

    final delay = _nextBackoffDelay();
    _reconnectAttempt++;
    _log.i(
      () => 'Scheduling reconnect attempt #$_reconnectAttempt in ${delay.inSeconds}s',
    );

    _cancelReconnectTimer();
    _reconnectTimer = Timer(delay, () {
      if (_isDisposed || _manualDisconnect || _activeUri != uri) return;
      unawaited(_openSocket(uri, isReconnect: true));
    });
  }

  // Tính thời gian chờ theo cấp số nhân: initial * 2^attempt (giới hạn max 30s).
  Duration _nextBackoffDelay() {
    final multiplier = 1 << _reconnectAttempt.clamp(0, 10);
    final rawMs = initialReconnectDelay.inMilliseconds * multiplier;
    final cappedMs = rawMs.clamp(
      initialReconnectDelay.inMilliseconds,
      maxReconnectDelay.inMilliseconds,
    );
    return Duration(milliseconds: cappedMs);
  }

  // Hủy lắng nghe và đóng socket cũ an toàn.
  Future<void> _closeActiveSocket() async {
    final sub = _socketSubscription;
    _socketSubscription = null;
    await sub?.cancel();

    final socket = _socket;
    _socket = null;
    if (socket != null) {
      try {
        await socket.close();
      } catch (_) {
        // Bỏ qua lỗi nếu socket vốn đã chết trước đó.
      }
    }
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _emitState(RealtimeConnectionState next) {
    if (_currentState == next || _isDisposed || _stateController.isClosed) {
      return;
    }
    _currentState = next;
    _stateController.add(next);
  }
}
