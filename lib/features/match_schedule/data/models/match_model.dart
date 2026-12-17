import '../../domain/entities/match_entity.dart';

/// Data transfer model for `football-data.org` v4 `/teams/66/matches` response.
class MatchModel {
  const MatchModel({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.status,
    required this.league,
    this.statusDetail,
    this.homeLogoUrl,
    this.awayLogoUrl,
    this.venue,
    this.homeScore,
    this.awayScore,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    final competition = _asMap(json['competition']);
    final homeTeamObj = _asMap(json['homeTeam']);
    final awayTeamObj = _asMap(json['awayTeam']);
    final scoreObj = _asMap(json['score']);
    final fullTime = _asMap(scoreObj?['fullTime']);

    final rawStatus = json['status']?.toString().toUpperCase() ?? 'SCHEDULED';
    final status = switch (rawStatus) {
      'FINISHED' => MatchStatus.finished,
      'IN_PLAY' || 'PAUSED' || 'LIVE' => MatchStatus.live,
      _ => MatchStatus.scheduled,
    };

    final statusDetail = switch (rawStatus) {
      'FINISHED' => 'FT',
      'IN_PLAY' || 'LIVE' => 'LIVE',
      'PAUSED' => 'HT',
      'POSTPONED' => 'Hoãn',
      'CANCELLED' => 'Hủy',
      _ => null,
    };

    final competitionName =
        competition?['name']?.toString() ?? 'Premier League';
    final matchday = json['matchday'];
    final leagueLabel = matchday is int
        ? '$competitionName • Vòng $matchday'
        : competitionName;

    final utcDate = json['utcDate']?.toString() ?? '';
    final kickoffAt =
        DateTime.tryParse(utcDate)?.toLocal() ?? DateTime.now();

    return MatchModel(
      id: json['id']?.toString() ?? '',
      homeTeam: _teamName(homeTeamObj),
      awayTeam: _teamName(awayTeamObj),
      homeLogoUrl: _nonEmpty(homeTeamObj?['crest']?.toString()),
      awayLogoUrl: _nonEmpty(awayTeamObj?['crest']?.toString()),
      homeScore: _asInt(fullTime?['home']),
      awayScore: _asInt(fullTime?['away']),
      kickoffAt: kickoffAt,
      status: status,
      statusDetail: statusDetail,
      league: leagueLabel,
      venue: _nonEmpty(json['venue']?.toString()),
    );
  }

  final String id;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final MatchStatus status;
  final String league;
  final String? statusDetail;
  final String? homeLogoUrl;
  final String? awayLogoUrl;
  final String? venue;
  final int? homeScore;
  final int? awayScore;

  MatchEntity toEntity() {
    return MatchEntity(
      id: id,
      homeTeam: homeTeam,
      awayTeam: awayTeam,
      kickoffAt: kickoffAt,
      status: status,
      league: league,
      statusDetail: statusDetail,
      homeLogoUrl: homeLogoUrl,
      awayLogoUrl: awayLogoUrl,
      venue: venue,
      homeScore: homeScore,
      awayScore: awayScore,
    );
  }

  static Map<String, dynamic>? _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  static String _teamName(Map<String, dynamic>? team) {
    return _nonEmpty(team?['shortName']?.toString()) ??
        _nonEmpty(team?['name']?.toString()) ??
        'TBD';
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String? _nonEmpty(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
