import '../../domain/entities/match_entity.dart';

/// Data transfer model for [MatchEntity] with JSON serialization.
class MatchModel {
  const MatchModel({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    this.homeScore,
    this.awayScore,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    return MatchModel(
      id: json['id']?.toString() ?? '',
      homeTeam: json['home_team']?.toString() ?? '',
      awayTeam: json['away_team']?.toString() ?? '',
      kickoffAt: DateTime.tryParse(json['kickoff_at']?.toString() ?? '') ??
          DateTime.now(),
      homeScore: json['home_score'] as int?,
      awayScore: json['away_score'] as int?,
    );
  }

  final String id;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final int? homeScore;
  final int? awayScore;

  MatchEntity toEntity() {
    return MatchEntity(
      id: id,
      homeTeam: homeTeam,
      awayTeam: awayTeam,
      kickoffAt: kickoffAt,
      homeScore: homeScore,
      awayScore: awayScore,
    );
  }
}
