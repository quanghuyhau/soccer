/// Centralized API endpoint paths (all relative, never start with `/`).
/// Keeping endpoints here prevents hardcoded path strings scattered across
/// datasources and makes backend API version changes easy to audit.
class ApiEndpoints {
  const ApiEndpoints._();

  // --- football-data.org v4 ---
  static const int manUtdTeamId = 66;
  static const String manUtdMatches = 'teams/$manUtdTeamId/matches';
  static const String premierLeagueStandings = 'competitions/PL/standings';

  // --- Fantasy Premier League (FPL) Official API ---
  static const String fplBootstrapStatic = 'bootstrap-static/';
}
