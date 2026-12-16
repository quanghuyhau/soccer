import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/repositories/match_repository.dart';
import '../datasources/match_remote_datasource.dart';

@LazySingleton(as: MatchRepository)
class MatchRepositoryImpl implements MatchRepository {
  const MatchRepositoryImpl(this._remoteDataSource);

  final MatchRemoteDataSource _remoteDataSource;

  @override
  Future<AppResult<List<MatchEntity>>> getMatches({
    required String leagueId,
  }) async {
    final result = await _remoteDataSource.getMatches(leagueId: leagueId);
    return result.map(
      (models) => models.map((m) => m.toEntity()).toList(growable: false),
    );
  }
}
