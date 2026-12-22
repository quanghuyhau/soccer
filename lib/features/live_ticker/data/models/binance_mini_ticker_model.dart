import '../../domain/entities/ticker_entity.dart';

// Lớp cha (sealed class) cho 2 loại gói tin nhận từ Binance Combined Stream:
// 1. BinanceMiniTickerModel (giá khớp, 24h open/high/low/volume)
// 2. BinanceDepthModel (sổ lệnh 3 mức Mua / 3 mức Bán)
sealed class BinanceStreamEvent {
  const BinanceStreamEvent();
}

// Model đọc JSON từ kênh `<symbol>@miniTicker` của Binance.
final class BinanceMiniTickerModel extends BinanceStreamEvent {
  const BinanceMiniTickerModel({
    required this.symbol,
    required this.closePrice,
    required this.openPrice,
    required this.highPrice,
    required this.lowPrice,
    required this.volume,
    required this.eventTimeMs,
  });

  final String symbol;
  final double closePrice; // Trường "c" trong JSON (giá mới nhất)
  final double openPrice; // Trường "o" (giá mở cửa 24h)
  final double highPrice; // Trường "h" (giá cao nhất 24h)
  final double lowPrice; // Trường "l" (giá thấp nhất 24h)
  final double volume; // Trường "v" (khối lượng 24h)
  final int eventTimeMs; // Trường "E" (thời gian sự kiện tính bằng ms)

  // Chuyển JSON thành Model; trả null nếu gói tin không đúng định dạng miniTicker.
  static BinanceMiniTickerModel? tryFromJson(Map<String, dynamic> json) {
    if (json['e'] != '24hrMiniTicker') return null;

    final symbol = json['s'] as String?;
    final close = _parseDouble(json['c']);
    final open = _parseDouble(json['o']);
    final high = _parseDouble(json['h']);
    final low = _parseDouble(json['l']);
    final volume = _parseDouble(json['v']);

    if (symbol == null ||
        close == null ||
        open == null ||
        high == null ||
        low == null ||
        volume == null) {
      return null;
    }

    final eventTime = (json['E'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;

    return BinanceMiniTickerModel(
      symbol: symbol.toUpperCase(),
      closePrice: close,
      openPrice: open,
      highPrice: high,
      lowPrice: low,
      volume: volume,
      eventTimeMs: eventTime,
    );
  }

  // Chuyển sang Entity của Domain, đồng thời so sánh với giá cũ để biết vừa tăng hay giảm
  // và giữ lại dữ liệu sổ lệnh (bids/asks) đang có của mã này.
  TickerEntity toEntity({
    TickerEntity? previous,
  }) {
    final prevPrice = previous?.price;
    final PriceDirection direction;
    if (prevPrice == null || closePrice == prevPrice) {
      direction = PriceDirection.unchanged;
    } else if (closePrice > prevPrice) {
      direction = PriceDirection.up;
    } else {
      direction = PriceDirection.down;
    }

    return TickerEntity(
      symbol: symbol,
      price: closePrice,
      openPrice: openPrice,
      highPrice: highPrice,
      lowPrice: lowPrice,
      volume: volume,
      priceDirection: direction,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(eventTimeMs),
      bids: previous?.bids ?? const [],
      asks: previous?.asks ?? const [],
      tickVersion: (previous?.tickVersion ?? 0) + 1,
    );
  }
}

// Model đọc JSON từ kênh `<symbol>@depth5@1000ms` (sổ lệnh 5 bước giá, lấy top 3).
final class BinanceDepthModel extends BinanceStreamEvent {
  const BinanceDepthModel({
    required this.symbol,
    required this.bids,
    required this.asks,
  });

  final String symbol;
  final List<OrderBookLevel> bids; // Danh sách lệnh Mua (giá giảm dần: Mua 1 -> Mua 3)
  final List<OrderBookLevel> asks; // Danh sách lệnh Bán (giá tăng dần: Bán 1 -> Bán 3)

  static BinanceDepthModel? tryFromJson(
    String symbol,
    Map<String, dynamic> json,
  ) {
    final rawBids = json['bids'];
    final rawAsks = json['asks'];
    if (rawBids is! List || rawAsks is! List) return null;

    return BinanceDepthModel(
      symbol: symbol.toUpperCase(),
      bids: _parseLevels(rawBids),
      asks: _parseLevels(rawAsks),
    );
  }

  // Mỗi phần tử từ Binance có dạng ["95100.00", "1.25"] -> [giá, khối lượng].
  static List<OrderBookLevel> _parseLevels(List<dynamic> raw) {
    final levels = <OrderBookLevel>[];
    for (final entry in raw.take(3)) {
      if (entry is List && entry.length >= 2) {
        final price = _parseDouble(entry[0]);
        final qty = _parseDouble(entry[1]);
        if (price != null && qty != null) {
          levels.add(OrderBookLevel(price: price, quantity: qty));
        }
      }
    }
    return levels;
  }
}

double? _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
