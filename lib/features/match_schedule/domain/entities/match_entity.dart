/// Pure domain entity representing a football match.
class MatchEntity {
  const MatchEntity({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    this.league = '',
    this.status,
    this.homeScore,
    this.awayScore,
  });

  final String id;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final String league;
  final String? status;
  final int? homeScore;
  final int? awayScore;
}
