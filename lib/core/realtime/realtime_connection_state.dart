// Các trạng thái trong vòng đời kết nối WebSocket.
enum RealtimeConnectionState {
  // Đã ngắt kết nối hoàn toàn (chủ động đóng hoặc chưa từng mở).
  disconnected,

  // Đang thực hiện bước bắt tay (Handshake) lần đầu lên Server.
  connecting,

  // Đã kết nối thành công — có thể gửi/nhận dữ liệu 2 chiều.
  connected,

  // Bị mất kết nối ngoài ý muốn — đang đếm ngược để tự động nối lại.
  reconnecting,
}
