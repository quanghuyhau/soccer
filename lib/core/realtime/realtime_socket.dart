// Lớp bọc (wrapper) cho WebSocket gốc của dart:io để có thể giả lập (mock)
// khi viết Unit Test mà không cần mở kết nối mạng thật.
abstract interface class RealtimeSocket {
  Stream<dynamic> get stream;
  void add(String data);
  Future<void> close([int? code, String? reason]);
}

// Hàm factory tạo kết nối socket (mặc định dùng WebSocket.connect).
typedef RealtimeSocketConnector = Future<RealtimeSocket> Function(
  Uri uri, {
  Duration pingInterval,
  Duration connectTimeout,
});
