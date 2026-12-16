import '../../../../core/common/app_result.dart';
import '../entities/match_entity.dart';

/// Contract between Domain and Data layers for match schedules.
abstract interface class MatchRepository {
  Future<AppResult<List<MatchEntity>>> getMatches({required String leagueId});
}
