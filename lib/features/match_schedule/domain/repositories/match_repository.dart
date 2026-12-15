import '../../../../core/utils/result.dart';
import '../entities/match_entity.dart';

/// Contract between Domain and Data layers for match schedules.
abstract interface class MatchRepository {
  Future<Result<List<MatchEntity>>> getMatches();
}
