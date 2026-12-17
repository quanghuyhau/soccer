enum MatchStatus {
  scheduled,
  live,
  finished,
}

/// Pure domain entity representing a Manchester United match.
class MatchEntity {
  const MatchEntity({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.status,
    this.league = 'Premier League',
    this.statusDetail,
    this.homeLogoUrl,
    this.awayLogoUrl,
    this.venue,
    this.homeScore,
    this.awayScore,
  });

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
}
