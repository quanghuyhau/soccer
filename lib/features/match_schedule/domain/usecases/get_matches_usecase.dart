import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/match_entity.dart';
import '../repositories/match_repository.dart';

@lazySingleton
class GetMatchesUseCase implements UseCase<List<MatchEntity>, NoParams> {
  const GetMatchesUseCase(this._repository);

  final MatchRepository _repository;

  @override
  Future<Result<List<MatchEntity>>> call(NoParams params) {
    return _repository.getMatches();
  }
}
