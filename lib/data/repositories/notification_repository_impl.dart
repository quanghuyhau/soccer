import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/services/app_data_source.dart';
import 'package:soccer/data/repositories/base_repository.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/notification_repository.dart';

@LazySingleton(as: NotificationRepository)
class NotificationRepositoryImpl extends BaseRepository
    implements NotificationRepository {
  const NotificationRepositoryImpl(this._dataSource);

  final NotificationDataSource _dataSource;

  @override
  Future<bool> initApp(InitAppRequest request) {
    return executeDataSourceRequest(() => _dataSource.initApp(request));
  }
}
