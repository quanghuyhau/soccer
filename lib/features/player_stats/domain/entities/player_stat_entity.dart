enum PlayerPosition {
  gk('GK'),
  def('DEF'),
  mid('MID'),
  fwd('FWD');

  const PlayerPosition(this.shortLabel);
  final String shortLabel;
}

/// Pure domain entity representing a Manchester United player's season stats.
class PlayerStatEntity {
  const PlayerStatEntity({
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
}
