import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/repositories/notification_repository.dart';

@lazySingleton
class NotificationUseCase {
  const NotificationUseCase(this._repository);

  final NotificationRepository _repository;

  Future<bool> initApp(InitAppRequest request) {
    return _repository.initApp(request);
  }
}
