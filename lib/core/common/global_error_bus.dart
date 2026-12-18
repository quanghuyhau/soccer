import 'dart:async';

import 'package:injectable/injectable.dart';

import 'app_error.dart';

/// App-wide error events handled at a single place in `SoccerApp`
/// (e.g. force logout, maintenance dialog, force update dialog).
sealed class GlobalErrorEvent {
  const GlobalErrorEvent();
}

final class SessionExpiredGlobalEvent extends GlobalErrorEvent {
  const SessionExpiredGlobalEvent();
}

final class MaintenanceGlobalEvent extends GlobalErrorEvent {
  const MaintenanceGlobalEvent();
}

final class ForceUpdateGlobalEvent extends GlobalErrorEvent {
  const ForceUpdateGlobalEvent();
}

/// Broadcast bus bridging `ApiClient` and the root app shell without coupling
/// `core/network` to Flutter UI or navigation.
@lazySingleton
class GlobalErrorBus {
  final StreamController<GlobalErrorEvent> _controller =
      StreamController<GlobalErrorEvent>.broadcast();

  Stream<GlobalErrorEvent> get events => _controller.stream;

  void emitIfGlobal(AppError error) {
    final event = _toGlobalEvent(error);
    if (event != null && !_controller.isClosed) {
      _controller.add(event);
    }
  }

  GlobalErrorEvent? _toGlobalEvent(AppError error) {
    return switch (error) {
      UnauthorizedError() => const SessionExpiredGlobalEvent(),
      HttpError(statusCode: 503) ||
      HttpError(code: 'SYS_MAINTENANCE') =>
        const MaintenanceGlobalEvent(),
      HttpError(statusCode: 426) ||
      HttpError(code: 'SYS_FORCE_UPDATE') =>
        const ForceUpdateGlobalEvent(),
      _ => null,
    };
  }

  Future<void> dispose() => _controller.close();
}
