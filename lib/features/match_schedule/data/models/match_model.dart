import '../../domain/entities/match_entity.dart';

/// Data transfer model for TheSportsDB `eventspastleague.php` response.
/// Isolates quirky API formats (e.g. string-encoded scores) from [MatchEntity].
class MatchModel {
  const MatchModel({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.league,
    this.status,
    this.homeScore,
    this.awayScore,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    final dateStr = json['dateEvent']?.toString() ?? '';
    final timeStr = json['strTime']?.toString() ?? '';
    final combined = timeStr.isNotEmpty ? '${dateStr}T$timeStr' : dateStr;

    return MatchModel(
      id: json['idEvent']?.toString() ?? '',
      homeTeam: json['strHomeTeam']?.toString() ?? '',
      awayTeam: json['strAwayTeam']?.toString() ?? '',
      kickoffAt: DateTime.tryParse(combined) ??
          DateTime.tryParse(dateStr) ??
          DateTime.now(),
      league: json['strLeague']?.toString() ?? '',
      status: json['strStatus']?.toString(),
      homeScore: int.tryParse(json['intHomeScore']?.toString() ?? ''),
      awayScore: int.tryParse(json['intAwayScore']?.toString() ?? ''),
    );
  }

  final String id;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final String league;
  final String? status;
  final int? homeScore;
  final int? awayScore;

  MatchEntity toEntity() {
    return MatchEntity(
      id: id,
      homeTeam: homeTeam,
      awayTeam: awayTeam,
      kickoffAt: kickoffAt,
      league: league,
      status: status,
      homeScore: homeScore,
      awayScore: awayScore,
    );
  }
}
