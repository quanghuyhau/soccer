import 'package:soccer/domain/entities/notification_history_item.dart';

abstract class NotificationHistoryRepository {
  Future<void> saveNotification(NotificationHistoryItem notification);

  Future<List<NotificationHistoryItem>> getNotifications({int limit = 100});

  Future<void> markAsRead(String id);

  Future<void> markAllAsRead();

  Future<void> clear();
}
