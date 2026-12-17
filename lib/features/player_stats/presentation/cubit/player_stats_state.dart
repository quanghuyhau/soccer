import '../../../../core/ui/ui_error.dart';
import '../../domain/entities/player_stat_entity.dart';

enum PlayerStatSort {
  goals('⚽ Bàn thắng'),
  assists('🎯 Kiến tạo'),
  yellowCards('🟨 Thẻ vàng'),
  redCards('🟥 Thẻ đỏ'),
  minutes('⏱️ Phút');

  const PlayerStatSort(this.label);
  final String label;
}

sealed class PlayerStatsState {
  const PlayerStatsState();
}

final class PlayerStatsInitial extends PlayerStatsState {
  const PlayerStatsInitial();
}

final class PlayerStatsLoading extends PlayerStatsState {
  const PlayerStatsLoading();
}

final class PlayerStatsLoaded extends PlayerStatsState {
  const PlayerStatsLoaded({
    required this.players,
    required this.sortBy,
  });

  final List<PlayerStatEntity> players;
  final PlayerStatSort sortBy;
}

final class PlayerStatsError extends PlayerStatsState {
  const PlayerStatsError(this.error);
  final UiError error;
}

sealed class PlayerStatsEffect {
  const PlayerStatsEffect();
}
