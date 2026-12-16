import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/network/api_client.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<AppResult<List<MatchModel>>> getMatches();
}

@LazySingleton(as: MatchRemoteDataSource)
class MatchRemoteDataSourceImpl implements MatchRemoteDataSource {
  const MatchRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<AppResult<List<MatchModel>>> getMatches() {
    return _apiClient.get<List<MatchModel>>(
      'matches',
      parser: (json) {
        if (json is! List) return const [];
        return json
            .whereType<Map<String, dynamic>>()
            .map(MatchModel.fromJson)
            .toList(growable: false);
      },
    );
  }
}
