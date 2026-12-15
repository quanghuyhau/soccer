import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/repositories/match_repository.dart';
import '../datasources/match_remote_datasource.dart';

@LazySingleton(as: MatchRepository)
class MatchRepositoryImpl implements MatchRepository {
  const MatchRepositoryImpl(this._remoteDataSource);

  final MatchRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<MatchEntity>>> getMatches() async {
    try {
      final models = await _remoteDataSource.getMatches();
      return Success(models.map((m) => m.toEntity()).toList());
    } on NetworkException catch (e) {
      return ResultFailure(NetworkFailure(e.message));
    } on UnauthorizedException catch (e) {
      return ResultFailure(UnauthorizedFailure(e.message));
    } on ServerException catch (e) {
      return ResultFailure(
        ServerFailure(e.message, statusCode: e.statusCode),
      );
    } catch (e) {
      return ResultFailure(UnexpectedFailure(e.toString()));
    }
  }
}
