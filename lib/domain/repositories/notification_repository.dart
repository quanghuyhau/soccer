import 'package:soccer/domain/entities/app_models.dart';

abstract class NotificationRepository {
  Future<bool> initApp(InitAppRequest request);
}
