import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/player_stat_entity.dart';
import '../repositories/player_stats_repository.dart';

@lazySingleton
class GetManUtdPlayerStatsUseCase
    implements UseCase<List<PlayerStatEntity>, NoParams> {
  const GetManUtdPlayerStatsUseCase(this._repository);

  final PlayerStatsRepository _repository;

  @override
  Future<AppResult<List<PlayerStatEntity>>> call(NoParams params) {
    return _repository.getManUtdPlayerStats();
  }
}
