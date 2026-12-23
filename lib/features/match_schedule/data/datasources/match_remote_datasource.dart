import '../../../../core/common/app_result.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<AppResult<List<MatchModel>>> getMatches();
}
