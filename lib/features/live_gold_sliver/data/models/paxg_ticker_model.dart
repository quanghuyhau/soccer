// Lớp cha cho 2 loại gói tin nhận được từ Binance Combined Stream cho vàng PAXG:
// 1. PaxgTickerModel: giá khớp 24h (miniTicker)
// 2. PaxgDepthModel: giá Mua tốt nhất (bestBid) & Bán tốt nhất (bestAsk) từ depth5
sealed class PaxgStreamEvent {
  const PaxgStreamEvent();
}

final class PaxgTickerModel extends PaxgStreamEvent {
  const PaxgTickerModel({
    required this.closePrice,
    required this.openPrice,
    required this.eventTimeMs,
  });

  final double closePrice; // Trường "c": giá vàng hiện tại (USD / oz)
  final double openPrice; // Trường "o": giá mở cửa 24h (để tính %)
  final int eventTimeMs; // Trường "E": thời gian tick (ms)

  static PaxgTickerModel? tryFromJson(Map<String, dynamic> json) {
    if (json['e'] != '24hrMiniTicker') return null;
    if ((json['s'] as String?)?.toUpperCase() != 'PAXGUSDT') return null;

    final close = _toDouble(json['c']);
    final open = _toDouble(json['o']);
    if (close == null || open == null) return null;

    return PaxgTickerModel(
      closePrice: close,
      openPrice: open,
      eventTimeMs:
      (json['E'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}

final class PaxgDepthModel extends PaxgStreamEvent {
  const PaxgDepthModel({
    required this.bestBid,
    required this.bestAsk,
  });

  final double bestBid; // Giá đặt mua cao nhất (Mua vào)
  final double bestAsk; // Giá đặt bán thấp nhất (Bán ra)

  static PaxgDepthModel? tryFromJson(Map<String, dynamic> json) {
    final bids = json['bids'];
    final asks = json['asks'];
    if (bids is! List || asks is! List || bids.isEmpty || asks.isEmpty) {
      return null;
    }

    final firstBid = bids.first;
    final firstAsk = asks.first;
    if (firstBid is! List || firstAsk is! List) return null;

    final bid = _toDouble(firstBid.first);
    final ask = _toDouble(firstAsk.first);
    if (bid == null || ask == null) return null;

    return PaxgDepthModel(bestBid: bid, bestAsk: ask);
  }
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}