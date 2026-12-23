import '../../../../core/common/app_result.dart';
import '../models/player_stat_model.dart';

abstract interface class PlayerStatsRemoteDataSource {
  Future<AppResult<List<PlayerStatModel>>> getManUtdPlayerStats();
}
