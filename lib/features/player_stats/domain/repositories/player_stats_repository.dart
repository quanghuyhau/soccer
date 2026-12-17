import '../../../../core/common/app_result.dart';
import '../entities/player_stat_entity.dart';

abstract interface class PlayerStatsRepository {
  Future<AppResult<List<PlayerStatEntity>>> getManUtdPlayerStats();
}
