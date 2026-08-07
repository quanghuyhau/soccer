import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/notification_history_item.dart';
import 'package:soccer/domain/repositories/notification_history_repository.dart';

@lazySingleton
class NotificationHistoryUseCase {
  const NotificationHistoryUseCase(this._repository);

  final NotificationHistoryRepository _repository;

  Future<void> saveNotification(NotificationHistoryItem notification) {
    return _repository.saveNotification(notification);
  }

  Future<List<NotificationHistoryItem>> getNotifications({int limit = 100}) {
    return _repository.getNotifications(limit: limit);
  }

  Future<void> markAsRead(String id) {
    return _repository.markAsRead(id);
  }

  Future<void> markAllAsRead() {
    return _repository.markAllAsRead();
  }

  Future<void> clear() {
    return _repository.clear();
  }
}
