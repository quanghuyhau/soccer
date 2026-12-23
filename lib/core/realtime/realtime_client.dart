import '../domain/data_resetter.dart';
import 'realtime_connection_state.dart';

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
