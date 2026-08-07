import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/local/db/notification_local_data_source.dart';
import 'package:soccer/data/models/local/notification_local_model.dart';
import 'package:soccer/data/repositories/base_repository.dart';
import 'package:soccer/domain/entities/notification_history_item.dart';
import 'package:soccer/domain/repositories/notification_history_repository.dart';

@LazySingleton(as: NotificationHistoryRepository)
class NotificationHistoryRepositoryImpl extends BaseRepository
    implements NotificationHistoryRepository {
  const NotificationHistoryRepositoryImpl(this._localDataSource);

  final NotificationLocalDataSource _localDataSource;

  @override
  Future<void> saveNotification(NotificationHistoryItem notification) {
    return executeDataSourceRequest(
      () => _localDataSource.save(
        NotificationLocalModel.fromEntity(notification),
      ),
    );
  }

  @override
  Future<List<NotificationHistoryItem>> getNotifications({int limit = 100}) {
    return executeDataSourceRequest(() async {
      final notifications = await _localDataSource.getNotifications(
        limit: limit,
      );
      return notifications
          .map((notification) => notification.toEntity())
          .toList();
    });
  }

  @override
  Future<void> markAsRead(String id) {
    return executeDataSourceRequest(() => _localDataSource.markAsRead(id));
  }

  @override
  Future<void> markAllAsRead() {
    return executeDataSourceRequest(_localDataSource.markAllAsRead);
  }

  @override
  Future<void> clear() {
    return executeDataSourceRequest(_localDataSource.clear);
  }
}
