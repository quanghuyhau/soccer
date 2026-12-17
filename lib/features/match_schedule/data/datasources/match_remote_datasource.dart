import 'package:injectable/injectable.dart';

import '../../../../app/config/app_config.dart';
import '../../../../core/common/app_result.dart';
import '../../../../core/network/api_client.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<AppResult<List<MatchModel>>> getMatches();
}

/// Fetches full-season schedule & results for Manchester United
/// (football-data.org v4 Team ID: 66).
@LazySingleton(as: MatchRemoteDataSource)
class MatchRemoteDataSourceImpl implements MatchRemoteDataSource {
  const MatchRemoteDataSourceImpl(this._apiClient, this._config);

  final ApiClient _apiClient;
  final AppConfig _config;

  static const String _manUtdMatchesPath = 'teams/66/matches';

  @override
  Future<AppResult<List<MatchModel>>> getMatches() {
    final token = _config.footballDataToken;
    return _apiClient.get<List<MatchModel>>(
      _manUtdMatchesPath,
      authenticated: false,
      headers: token.isNotEmpty ? {'X-Auth-Token': token} : null,
      parser: (json) {
        if (json is! Map<String, dynamic>) return const [];
        final matches = json['matches'];
        if (matches is! List) return const [];
        return matches
            .whereType<Map<String, dynamic>>()
            .map(MatchModel.fromJson)
            .toList(growable: false);
      },
    );
  }
}
