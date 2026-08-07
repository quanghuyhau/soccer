import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/domain/use_cases/app_use_case.dart';
import 'package:soccer/presentation/screens/notifications/state/notifications_state.dart';

@injectable
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._useCase) : super(const NotificationsLoading()) {
    load();
  }

  final AppUseCase _useCase;

  Future<void> load() async {
    emit(const NotificationsLoading());
    try {
      final notifications = await _useCase.notificationHistory
          .getNotifications();
      emit(NotificationsSuccess(notifications));
    } catch (error, stackTrace) {
      emit(NotificationsFailure.from(error, stackTrace));
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _useCase.notificationHistory.markAsRead(id);
      await load();
    } catch (error, stackTrace) {
      emit(NotificationsFailure.from(error, stackTrace));
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _useCase.notificationHistory.markAllAsRead();
      await load();
    } catch (error, stackTrace) {
      emit(NotificationsFailure.from(error, stackTrace));
    }
  }

  Future<void> clear() async {
    try {
      await _useCase.notificationHistory.clear();
      await load();
    } catch (error, stackTrace) {
      emit(NotificationsFailure.from(error, stackTrace));
    }
  }
}
