import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/presentation/common/base_state.dart';

sealed class NotificationsState
    extends AppState<List<NotificationHistoryItem>> {
  const NotificationsState();
}

class NotificationsLoading extends AppLoading<List<NotificationHistoryItem>>
    implements NotificationsState {
  const NotificationsLoading();
}

class NotificationsSuccess extends AppSuccess<List<NotificationHistoryItem>>
    implements NotificationsState {
  const NotificationsSuccess(super.data);
}

class NotificationsFailure extends AppFailure<List<NotificationHistoryItem>>
    implements NotificationsState {
  const NotificationsFailure({
    required super.message,
    super.backendCode,
    super.statusCode,
    super.errors,
    super.error,
    super.stackTrace,
  });

  factory NotificationsFailure.from(Object error, [StackTrace? stackTrace]) {
    final failure = AppFailure<List<NotificationHistoryItem>>.from(
      error,
      stackTrace,
    );
    return NotificationsFailure(
      message: failure.message,
      backendCode: failure.backendCode,
      statusCode: failure.statusCode,
      errors: failure.errors,
      error: failure.error,
      stackTrace: failure.stackTrace,
    );
  }
}
