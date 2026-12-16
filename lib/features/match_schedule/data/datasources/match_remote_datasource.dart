import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/network/api_client.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<AppResult<List<MatchModel>>> getMatches({required String leagueId});
}

@LazySingleton(as: MatchRemoteDataSource)
class MatchRemoteDataSourceImpl implements MatchRemoteDataSource {
  const MatchRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<AppResult<List<MatchModel>>> getMatches({required String leagueId}) {
    return _apiClient.get<List<MatchModel>>(
      'eventspastleague.php',
      queryParameters: {'id': leagueId},
      authenticated: false,
      parser: (json) {
        if (json is! Map<String, dynamic>) return const [];
        final events = json['events'];
        if (events is! List) return const [];
        return events
            .whereType<Map<String, dynamic>>()
            .map(MatchModel.fromJson)
            .toList(growable: false);
      },
    );
  }
}
