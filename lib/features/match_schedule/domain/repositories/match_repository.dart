import '../../../../core/common/app_result.dart';
import '../entities/match_entity.dart';

/// Contract between Domain and Data layers for Manchester United matches.
abstract interface class MatchRepository {
  Future<AppResult<List<MatchEntity>>> getMatches();
}
