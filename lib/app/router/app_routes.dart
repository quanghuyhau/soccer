/// Centralized route names and paths for the entire app.
/// Never hardcode route strings inside pages or widgets.
class AppRoutes {
  const AppRoutes._();

  static const String homePath = '/';
  static const String homeName = 'home';

  static const String matchDetailPath = '/matches/:id';
  static const String matchDetailName = 'match_detail';

  static const String liveTickerPath = '/live-ticker';
  static const String liveTickerName = 'live_ticker';


  static const String goldSilverPath = '/gold-silver';
  static const String goldSilverName = 'gold_silver';
}
