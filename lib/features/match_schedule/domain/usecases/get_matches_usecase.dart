import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/match_entity.dart';
import '../repositories/match_repository.dart';

@lazySingleton
class GetMatchesUseCase implements NoParamsUseCase<List<MatchEntity>> {
  const GetMatchesUseCase(this._repository);

  final MatchRepository _repository;

  @override
  Future<AppResult<List<MatchEntity>>> execute() {
    return _repository.getMatches();
  }
}
