// Hướng biến động của nhịp giá mới nhất so với nhịp giá ngay trước đó.
enum PriceDirection { up, down, unchanged }

// Một mức giá + khối lượng trong sổ lệnh (dùng cho Mua 1-3 và Bán 1-3).
class OrderBookLevel {
  const OrderBookLevel({
    required this.price,
    required this.quantity,
  });

  final double price; // Mức giá đặt mua/bán
  final double quantity; // Khối lượng đang chờ ở mức giá đó
}

// Thực thể Domain đại diện cho 1 dòng hoàn chỉnh trên bảng giá realtime
// (gộp dữ liệu từ kênh miniTicker và kênh sổ lệnh depth5).
class TickerEntity {
  const TickerEntity({
    required this.symbol,
    required this.price,
    required this.openPrice,
    required this.highPrice,
    required this.lowPrice,
    required this.volume,
    required this.priceDirection,
    required this.updatedAt,
    this.bids = const [],
    this.asks = const [],
    this.tickVersion = 0,
  });

  final String symbol; // Mã đầy đủ viết hoa, vd: BTCUSDT
  final double price; // Giá khớp gần nhất
  final double openPrice; // Giá mở cửa 24h (làm mốc tham chiếu tính +/-)
  final double highPrice; // Giá cao nhất 24h
  final double lowPrice; // Giá thấp nhất 24h
  final double volume; // Tổng khối lượng giao dịch 24h
  final PriceDirection priceDirection; // Tăng / Giảm / Đứng giá so với nhịp trước
  final DateTime updatedAt; // Thời điểm nhận gói tin mới nhất

  // 3 mức giá đặt Mua tốt nhất (index 0 = Mua 1 giá cao nhất, 1 = Mua 2, 2 = Mua 3).
  final List<OrderBookLevel> bids;

  // 3 mức giá đặt Bán tốt nhất (index 0 = Bán 1 giá thấp nhất, 1 = Bán 2, 2 = Bán 3).
  final List<OrderBookLevel> asks;

  // Số thứ tự phiên bản cập nhật (tăng dần mỗi lần có gói tin mới).
  final int tickVersion;

  // Tên mã ngắn hiển thị ở cột cố định bên trái, vd: BTCUSDT -> BTC.
  String get shortCode {
    if (symbol.endsWith('USDT') && symbol.length > 4) {
      return symbol.substring(0, symbol.length - 4);
    }
    return symbol;
  }

  // Tên cặp tiền đầy đủ, vd: BTC / USDT.
  String get displayPair => '$shortCode / USDT';

  // Mức thay đổi tuyệt đối so với giá mở cửa 24h (cột +/-).
  double get changeAmount => price - openPrice;

  // Phần trăm tăng/giảm 24h so với giá mở cửa.
  double get changePercent {
    if (openPrice == 0) return 0;
    return ((price - openPrice) / openPrice) * 100;
  }

  TickerEntity copyWith({
    double? price,
    double? openPrice,
    double? highPrice,
    double? lowPrice,
    double? volume,
    PriceDirection? priceDirection,
    DateTime? updatedAt,
    List<OrderBookLevel>? bids,
    List<OrderBookLevel>? asks,
    int? tickVersion,
  }) {
    return TickerEntity(
      symbol: symbol,
      price: price ?? this.price,
      openPrice: openPrice ?? this.openPrice,
      highPrice: highPrice ?? this.highPrice,
      lowPrice: lowPrice ?? this.lowPrice,
      volume: volume ?? this.volume,
      priceDirection: priceDirection ?? this.priceDirection,
      updatedAt: updatedAt ?? this.updatedAt,
      bids: bids ?? this.bids,
      asks: asks ?? this.asks,
      tickVersion: tickVersion ?? this.tickVersion,
    );
  }
}

// Một dòng nhật ký sự kiện WebSocket (CONNECT, OPEN, SUBSCRIBE, ACK...) để hiện lên UI.
class RealtimeEventLog {
  const RealtimeEventLog({
    required this.timestamp,
    required this.tag,
    required this.message,
  });

  final DateTime timestamp;
  final String tag;
  final String message;
}
