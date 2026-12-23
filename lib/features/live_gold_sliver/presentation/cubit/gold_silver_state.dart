import '../../../../core/realtime/realtime_connection_state.dart';
import '../../domain/entities/metal_quote_entity.dart';

// Trạng thái hiển thị của màn hình Bảng giá Vàng & Bạc realtime.
class GoldSilverState {
  const GoldSilverState({
    required this.connectionState,
    required this.quotes,
    required this.totalTicks,
    this.lastUpdatedAt,
  });

  factory GoldSilverState.initial() => const GoldSilverState(
    connectionState: RealtimeConnectionState.disconnected,
    quotes: [],
    totalTicks: 0,
  );

  final RealtimeConnectionState connectionState;
  final List<MetalQuoteEntity> quotes;
  final int totalTicks; // Đếm số nhịp giá đã nhận
  final DateTime? lastUpdatedAt;

  // Chỉ cho phép đặt lệnh Mua/Bán khi WebSocket đang trực tuyến (an toàn Fintech).
  bool get canTrade => connectionState == RealtimeConnectionState.connected;

  GoldSilverState copyWith({
    RealtimeConnectionState? connectionState,
    List<MetalQuoteEntity>? quotes,
    int? totalTicks,
    DateTime? lastUpdatedAt,
  }) {
    return GoldSilverState(
      connectionState: connectionState ?? this.connectionState,
      quotes: quotes ?? this.quotes,
      totalTicks: totalTicks ?? this.totalTicks,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }
}

// Hiệu ứng bắn 1 lần (ví dụ: thông báo khi bấm vào dòng đặt lệnh).
sealed class GoldSilverEffect {
  const GoldSilverEffect();
}

final class GoldSilverQuoteSelectedEffect extends GoldSilverEffect {
  const GoldSilverQuoteSelectedEffect(this.quote);
  final MetalQuoteEntity quote;
}