import 'package:injectable/injectable.dart';

import '../../../../core/common/app_result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/player_stat_model.dart';

abstract interface class PlayerStatsRemoteDataSource {
  Future<AppResult<List<PlayerStatModel>>> getManUtdPlayerStats();
}

/// Fetches current-season Premier League player stats from official FPL API
/// and filters players belonging to Manchester United.
@LazySingleton(as: PlayerStatsRemoteDataSource)
class PlayerStatsRemoteDataSourceImpl implements PlayerStatsRemoteDataSource {
  const PlayerStatsRemoteDataSourceImpl(
    @Named('fplApiClient') this._fplApiClient,
  );

  final ApiClient _fplApiClient;

  @override
  Future<AppResult<List<PlayerStatModel>>> getManUtdPlayerStats() {
    return _fplApiClient.get<List<PlayerStatModel>>(
      ApiEndpoints.fplBootstrapStatic,
      authenticated: false,
      parser: (json) {
        if (json is! Map<String, dynamic>) return const [];

        final teams = json['teams'];
        final elements = json['elements'];
        if (teams is! List || elements is! List) return const [];

        final muTeamId = _findManUtdTeamId(teams);
        if (muTeamId == null) return const [];

        return elements
            .whereType<Map<String, dynamic>>()
            .where((player) => player['team'] == muTeamId)
            .map(PlayerStatModel.fromJson)
            .toList(growable: false);
      },
    );
  }

  int? _findManUtdTeamId(List<dynamic> teams) {
    for (final raw in teams) {
      if (raw is! Map<String, dynamic>) continue;
      final shortName = raw['short_name']?.toString().toUpperCase() ?? '';
      final name = raw['name']?.toString().toLowerCase() ?? '';
      if (shortName == 'MUN' ||
          name.contains('man utd') ||
          name.contains('manchester united')) {
        final id = raw['id'];
        if (id is int) return id;
      }
    }
    return null;
  }
}
