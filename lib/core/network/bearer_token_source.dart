import 'dart:async';

/// Wrapper around an access token whose [toString] never exposes the raw value.
final class BearerToken {
  const BearerToken(this.value);

  final String value;

  @override
  String toString() => 'BearerToken(***)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearerToken && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Source for current and refreshed access tokens.
/// Implemented by the auth data module when authentication is added.
abstract interface class BearerTokenSource {
  Future<BearerToken?> current();
  Future<BearerToken?> refresh(BearerToken rejected);
}

/// Guarantees that concurrent 401 responses share a single in-flight refresh call.
class SingleFlightTokenRefresher {
  SingleFlightTokenRefresher(this._source);

  final BearerTokenSource _source;
  Completer<BearerToken?>? _inFlight;

  Future<BearerToken?> current() => _source.current();

  Future<BearerToken?> refresh(BearerToken rejected) {
    final existing = _inFlight;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<BearerToken?>();
    _inFlight = completer;

    _runRefresh(rejected, completer);
    return completer.future;
  }

  Future<void> _runRefresh(
    BearerToken rejected,
    Completer<BearerToken?> completer,
  ) async {
    try {
      final latest = await _source.current();
      if (latest != null && latest != rejected) {
        completer.complete(latest);
        return;
      }
      final refreshed = await _source.refresh(rejected);
      completer.complete(refreshed);
    } catch (_) {
      completer.complete(null);
    } finally {
      _inFlight = null;
    }
  }
}
