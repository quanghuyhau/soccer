import 'dart:io';

import 'realtime_socket.dart';

// Triển khai cụ thể của [RealtimeSocket] sử dụng `dart:io` [WebSocket].
class IoRealtimeSocket implements RealtimeSocket {
  IoRealtimeSocket(this._socket);

  final WebSocket _socket;

  @override
  Stream<dynamic> get stream => _socket;

  @override
  void add(String data) => _socket.add(data);

  @override
  Future<void> close([int? code, String? reason]) => _socket.close(code, reason);
}
