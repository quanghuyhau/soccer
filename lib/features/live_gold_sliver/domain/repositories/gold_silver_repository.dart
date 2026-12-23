import '../../../../core/domain/data_resetter.dart';
import '../../../../core/realtime/realtime_connection_state.dart';
import '../entities/metal_quote_entity.dart';

// Hợp đồng tầng Domain cho bảng giá Vàng & Bạc realtime.
// Cài DataResetter để khi Logout / hết phiên 401 -> tự xóa cache và cắt socket.
abstract interface class GoldSilverRepository implements DataResetter {
  // Luồng trạng thái kết nối WebSocket (connecting / connected / reconnecting / disconnected).
  Stream<RealtimeConnectionState> get connectionStates;

  // Trạng thái kết nối hiện tại.
  RealtimeConnectionState get currentConnectionState;

  // Luồng danh sách bảng giá Vàng & Bạc đã quy đổi sẵn.
  Stream<List<MetalQuoteEntity>> get quotesStream;

  // Mở kết nối và đăng ký nhận giá vàng realtime.
  Future<void> connect();

  // Đóng kết nối chủ động (khi thoát màn hình hoặc app xuống nền).
  Future<void> disconnect();
}