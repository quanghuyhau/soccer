import '../logging/app_log.dart';

final _log = AppLog.withTag('DataReset');

/// Hook implemented by every stateful store (secure storage, DB, caches, memory tokens)
/// so logout wipes all user data consistently.
abstract interface class DataResetter {
  Future<void> reset();
}

/// Runs all registered [DataResetter] instances sequentially on logout.
/// A failure in one store is logged (type only) and never blocks subsequent stores.
class AppDataResetCoordinator {
  const AppDataResetCoordinator(this._resetters);

  final List<DataResetter> _resetters;

  Future<void> resetAll() async {
    for (final resetter in _resetters) {
      try {
        await resetter.reset();
      } catch (e) {
        _log.e(
          () => 'Failed to reset store ${resetter.runtimeType}',
          error: e,
        );
      }
    }
  }
}
