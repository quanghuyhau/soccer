import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/match_entity.dart';
import '../repositories/match_repository.dart';

@lazySingleton
class GetMatchesUseCase implements UseCase<List<MatchEntity>, NoParams> {
  const GetMatchesUseCase(this._repository);

  final MatchRepository _repository;

  @override
  Future<AppResult<List<MatchEntity>>> call(NoParams params) {
    return _repository.getMatches();
  }
}
