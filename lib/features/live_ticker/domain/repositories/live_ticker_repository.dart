import '../../../../core/domain/data_resetter.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../entities/ticker_entity.dart';

// Hợp đồng tầng Domain để Cubit làm việc với bảng giá realtime
// mà không cần biết bên dưới đang dùng Binance hay giao thức JSON gì.
// Cài DataResetter để khi kết thúc phiên (Logout / 401) sẽ xóa sạch cache và ngắt socket.
abstract interface class LiveTickerRepository implements DataResetter {
  // Luồng trạng thái kết nối WebSocket.
  Stream<RealtimeConnectionState> get connectionStates;

  // Trạng thái kết nối hiện tại.
  RealtimeConnectionState get currentConnectionState;

  // Luồng dữ liệu từng dòng bảng giá đã được gộp (giá khớp + sổ lệnh Mua/Bán).
  Stream<TickerEntity> get tickerUpdates;

  // Luồng nhật ký các bước hoạt động WebSocket để theo dõi trên màn hình.
  Stream<RealtimeEventLog> get eventLogs;

  // Mở kết nối (hoặc cập nhật danh sách mã nếu đã kết nối) cho danh sách symbols.
  Future<void> connect(List<String> symbols);

  // Đăng ký nhận thêm các mã mới trên kết nối đang mở.
  void subscribe(List<String> symbols);

  // Hủy nhận dữ liệu các mã không còn xem nữa.
  void unsubscribe(List<String> symbols);

  // Đóng kết nối WebSocket chủ động.
  Future<void> disconnect();
}
