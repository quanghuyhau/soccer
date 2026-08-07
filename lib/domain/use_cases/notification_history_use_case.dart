import 'dart:async';

import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/notification_history_item.dart';
import 'package:soccer/domain/repositories/notification_history_repository.dart';

@lazySingleton
class NotificationHistoryUseCase {
  NotificationHistoryUseCase(this._repository);

  final NotificationHistoryRepository _repository;
  final _changesController = StreamController<void>.broadcast();

  Stream<void> get changes => _changesController.stream;

  Future<void> saveNotification(NotificationHistoryItem notification) async {
    await _repository.saveNotification(notification);
    _changesController.add(null);
  }

  Future<List<NotificationHistoryItem>> getNotifications({int limit = 100}) {
    return _repository.getNotifications(limit: limit);
  }

  Future<void> markAsRead(String id) async {
    await _repository.markAsRead(id);
    _changesController.add(null);
  }

  Future<void> markAllAsRead() async {
    await _repository.markAllAsRead();
    _changesController.add(null);
  }

  Future<void> clear() async {
    await _repository.clear();
    _changesController.add(null);
  }
}
