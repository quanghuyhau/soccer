import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/ticker_entity.dart';

// Các nhóm bảng giá hiển thị trên thanh tab (tương tự Bảng VN30 / HOSE / HNX).
enum MarketBoardTab {
  top15('Bảng Top 15', [
    'BTCUSDT',
    'ETHUSDT',
    'SOLUSDT',
    'BNBUSDT',
    'XRPUSDT',
    'ADAUSDT',
    'DOGEUSDT',
    'AVAXUSDT',
    'DOTUSDT',
    'LINKUSDT',
    'SUIUSDT',
    'TONUSDT',
    'LTCUSDT',
    'UNIUSDT',
    'NEARUSDT',
  ]),
  layer1('Bảng Layer 1', [
    'BTCUSDT',
    'ETHUSDT',
    'SOLUSDT',
    'AVAXUSDT',
    'ADAUSDT',
    'SUIUSDT',
    'NEARUSDT',
    'ATOMUSDT',
    'APTUSDT',
    'SEIUSDT',
  ]),
  defi('Bảng DeFi', [
    'UNIUSDT',
    'AAVEUSDT',
    'LINKUSDT',
    'LDOUSDT',
    'CRVUSDT',
    'PENDLEUSDT',
    'COMPUSDT',
    'SUSHIUSDT',
  ]),
  meme('Bảng Meme', [
    'DOGEUSDT',
    'SHIBUSDT',
    'PEPEUSDT',
    'WIFUSDT',
    'FLOKIUSDT',
    'BONKUSDT',
  ]);

  const MarketBoardTab(this.label, this.symbols);

  final String label;
  final List<String> symbols;
}

// Các kiểu sắp xếp dòng trên bảng giá (nút Mã A-Z góc trên bên phải).
enum TickerSortOrder {
  symbolAsc('Mã A-Z'),
  changeDesc('% Tăng'),
  changeAsc('% Giảm'),
  volumeDesc('Khối lượng');

  const TickerSortOrder(this.label);

  final String label;
}

// Trạng thái toàn màn hình của bảng giá WebSocket.
class LiveTickerState {
  const LiveTickerState({
    required this.connectionState,
    required this.activeBoard,
    required this.sortOrder,
    required this.subscribedSymbols,
    required this.tickers,
    required this.eventLogs,
    required this.totalMessagesReceived,
    this.lastUpdatedAt,
  });

  factory LiveTickerState.initial() => LiveTickerState(
        connectionState: RealtimeConnectionState.disconnected,
        activeBoard: MarketBoardTab.top15,
        sortOrder: TickerSortOrder.symbolAsc,
        subscribedSymbols: MarketBoardTab.top15.symbols.toSet(),
        tickers: const {},
        eventLogs: const [],
        totalMessagesReceived: 0,
      );

  final RealtimeConnectionState connectionState; // Trạng thái kết nối hiện tại
  final MarketBoardTab activeBoard; // Tab bảng giá đang xem
  final TickerSortOrder sortOrder; // Kiểu sắp xếp đang chọn
  final Set<String> subscribedSymbols; // Tập mã đang đăng ký nhận dữ liệu
  final Map<String, TickerEntity> tickers; // Map lưu dữ liệu mới nhất theo mã
  final List<RealtimeEventLog> eventLogs; // Danh sách log sự kiện WebSocket
  final int totalMessagesReceived; // Tổng số gói tin đã nhận được
  final DateTime? lastUpdatedAt; // Thời điểm nhận gói tin gần nhất

  List<String> get availableSymbols => activeBoard.symbols;

  // Lấy danh sách các dòng thuộc bảng hiện tại và sắp xếp lại ngay trong RAM
  // (không cần gọi lại mạng khi user đổi kiểu sort).
  List<TickerEntity> get orderedTickers {
    final result = <TickerEntity>[];
    for (final symbol in activeBoard.symbols) {
      if (!subscribedSymbols.contains(symbol)) continue;
      final ticker = tickers[symbol];
      if (ticker != null) {
        result.add(ticker);
      }
    }

    switch (sortOrder) {
      case TickerSortOrder.symbolAsc:
        result.sort((a, b) => a.shortCode.compareTo(b.shortCode));
      case TickerSortOrder.changeDesc:
        result.sort((a, b) => b.changePercent.compareTo(a.changePercent));
      case TickerSortOrder.changeAsc:
        result.sort((a, b) => a.changePercent.compareTo(b.changePercent));
      case TickerSortOrder.volumeDesc:
        result.sort((a, b) => b.volume.compareTo(a.volume));
    }
    return result;
  }

  // Đếm số mã tăng / giảm / đứng giá cho thẻ tổng quan thị trường (▲ ■ ▼).
  int get advancersCount =>
      orderedTickers.where((t) => t.changePercent > 0.01).length;
  int get declinersCount =>
      orderedTickers.where((t) => t.changePercent < -0.01).length;
  int get unchangedCount =>
      orderedTickers.length - advancersCount - declinersCount;

  // Tính % tăng/giảm trung bình của toàn bộ các mã đang hiển thị trên bảng.
  double get boardAverageChangePercent {
    final list = orderedTickers;
    if (list.isEmpty) return 0;
    final sum = list.fold<double>(0, (acc, t) => acc + t.changePercent);
    return sum / list.length;
  }

  LiveTickerState copyWith({
    RealtimeConnectionState? connectionState,
    MarketBoardTab? activeBoard,
    TickerSortOrder? sortOrder,
    Set<String>? subscribedSymbols,
    Map<String, TickerEntity>? tickers,
    List<RealtimeEventLog>? eventLogs,
    int? totalMessagesReceived,
    DateTime? lastUpdatedAt,
  }) {
    return LiveTickerState(
      connectionState: connectionState ?? this.connectionState,
      activeBoard: activeBoard ?? this.activeBoard,
      sortOrder: sortOrder ?? this.sortOrder,
      subscribedSymbols: subscribedSymbols ?? this.subscribedSymbols,
      tickers: tickers ?? this.tickers,
      eventLogs: eventLogs ?? this.eventLogs,
      totalMessagesReceived:
          totalMessagesReceived ?? this.totalMessagesReceived,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }
}

// Hiệu ứng bắn 1 lần (toast/snackbar) tách riêng khỏi State.
sealed class LiveTickerEffect {
  const LiveTickerEffect();
}

final class LiveTickerToastEffect extends LiveTickerEffect {
  const LiveTickerToastEffect(this.message);
  final String message;
}
