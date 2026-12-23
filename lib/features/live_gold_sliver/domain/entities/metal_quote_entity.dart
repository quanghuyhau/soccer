// Hướng biến động của nhịp giá mới nhất so với nhịp ngay trước đó.
enum MetalPriceDirection { up, down, unchanged }

// Một dòng sản phẩm Vàng / Bạc hiển thị trên bảng giá realtime.
class MetalQuoteEntity {
  const MetalQuoteEntity({
    required this.code,
    required this.name,
    required this.unit,
    required this.bid,
    required this.ask,
    required this.changePercent,
    required this.direction,
    required this.isGold,
    required this.updatedAt,
  });

  final String code; // Mã ngắn: XAU, SJC, 9999, XAG, AG99
  final String name; // Tên hiển thị: Vàng Miếng SJC, Bạc Miếng 999...
  final String unit; // Đơn vị: USD / oz, Tr.đ / lượng, Tr.đ / chỉ
  final double bid; // Giá Mua vào
  final double ask; // Giá Bán ra
  final double changePercent; // % biến động 24h
  final MetalPriceDirection direction; // Hướng tăng/giảm để nháy màu xanh/đỏ
  final bool isGold; // true = Vàng (huy hiệu vàng kim), false = Bạc
  final DateTime updatedAt; // Thời điểm cập nhật mới nhất

  // Chênh lệch Mua - Bán (Spread) — thông số đặc trưng của bảng giá Vàng/Bạc.
  double get spread => ask - bid;
}