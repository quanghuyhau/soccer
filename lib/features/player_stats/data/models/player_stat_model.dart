import '../../domain/entities/player_stat_entity.dart';

/// Data transfer model for Fantasy Premier League `bootstrap-static` player objects.
class PlayerStatModel {
  const PlayerStatModel({
    required this.id,
    required this.name,
    required this.fullName,
    required this.position,
    required this.goals,
    required this.assists,
    required this.yellowCards,
    required this.redCards,
    required this.minutes,
    required this.cleanSheets,
    this.photoUrl,
  });

  factory PlayerStatModel.fromJson(Map<String, dynamic> json) {
    final first = json['first_name']?.toString().trim() ?? '';
    final second = json['second_name']?.toString().trim() ?? '';
    final webName = json['web_name']?.toString().trim() ?? '';
    final fullName = '$first $second'.trim();

    final position = switch (_asInt(json['element_type'])) {
      1 => PlayerPosition.gk,
      2 => PlayerPosition.def,
      3 => PlayerPosition.mid,
      _ => PlayerPosition.fwd,
    };

    final code = _asInt(json['code']);
    final photoUrl = code > 0
        ? 'https://resources.premierleague.com/premierleague/photos/players/110x140/p$code.png'
        : null;

    return PlayerStatModel(
      id: _asInt(json['id']),
      name: webName.isNotEmpty ? webName : fullName,
      fullName: fullName.isNotEmpty ? fullName : webName,
      position: position,
      goals: _asInt(json['goals_scored']),
      assists: _asInt(json['assists']),
      yellowCards: _asInt(json['yellow_cards']),
      redCards: _asInt(json['red_cards']),
      minutes: _asInt(json['minutes']),
      cleanSheets: _asInt(json['clean_sheets']),
      photoUrl: photoUrl,
    );
  }

  final int id;
  final String name;
  final String fullName;
  final PlayerPosition position;
  final int goals;
  final int assists;
  final int yellowCards;
  final int redCards;
  final int minutes;
  final int cleanSheets;
  final String? photoUrl;

  PlayerStatEntity toEntity() {
    return PlayerStatEntity(
      id: id,
      name: name,
      fullName: fullName,
      position: position,
      goals: goals,
      assists: assists,
      yellowCards: yellowCards,
      redCards: redCards,
      minutes: minutes,
      cleanSheets: cleanSheets,
      photoUrl: photoUrl,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }
}
