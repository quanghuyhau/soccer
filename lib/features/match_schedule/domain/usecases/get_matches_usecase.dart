import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/match_entity.dart';
import '../repositories/match_repository.dart';

final class GetMatchesParams {
  const GetMatchesParams({this.leagueId = '4328'});

  /// TheSportsDB league ID (default: 4328 = English Premier League).
  final String leagueId;
}

@lazySingleton
class GetMatchesUseCase
    implements UseCase<List<MatchEntity>, GetMatchesParams> {
  const GetMatchesUseCase(this._repository);

  final MatchRepository _repository;

  @override
  Future<AppResult<List<MatchEntity>>> call(GetMatchesParams params) {
    return _repository.getMatches(leagueId: params.leagueId);
  }
}
