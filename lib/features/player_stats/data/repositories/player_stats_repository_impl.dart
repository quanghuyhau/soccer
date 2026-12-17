import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../domain/entities/player_stat_entity.dart';
import '../../domain/repositories/player_stats_repository.dart';
import '../datasources/player_stats_remote_datasource.dart';

@LazySingleton(as: PlayerStatsRepository)
class PlayerStatsRepositoryImpl implements PlayerStatsRepository {
  const PlayerStatsRepositoryImpl(this._remoteDataSource);

  final PlayerStatsRemoteDataSource _remoteDataSource;

  @override
  Future<AppResult<List<PlayerStatEntity>>> getManUtdPlayerStats() async {
    final result = await _remoteDataSource.getManUtdPlayerStats();
    return result.map(
      (models) => models.map((m) => m.toEntity()).toList(growable: false),
    );
  }
}
