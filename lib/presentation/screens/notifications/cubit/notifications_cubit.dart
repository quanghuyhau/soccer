import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/use_cases/app_use_case.dart';
import 'package:soccer/presentation/screens/notifications/state/notifications_state.dart';
import 'package:soccer/utilities/utils/app_utils.dart';

@injectable
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._useCase) : super(const NotificationsLoading()) {
    _changesSubscription = _useCase.notificationHistory.changes.listen(
      (_) => load(),
    );
    load();
  }

  final AppUseCase _useCase;
  late final StreamSubscription<void> _changesSubscription;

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

  Future<void> createDebugNotification() async {
    try {
      await _useCase.notificationHistory.saveNotification(
        NotificationHistoryItem(
          id: Utils.generateRequestId(),
          title: 'SQLite test',
          body: 'Thông báo này được tạo trực tiếp trên máy để test SQLite.',
          type: 'LOCAL_TEST',
          payloadJson: '{"source":"debug"}',
          receivedAt: DateTime.now(),
          isRead: false,
        ),
      );
    } catch (error, stackTrace) {
      emit(NotificationsFailure.from(error, stackTrace));
    }
  }

  @override
  Future<void> close() async {
    await _changesSubscription.cancel();
    return super.close();
  }
}
