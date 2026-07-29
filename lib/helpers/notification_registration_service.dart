import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/use_cases/app_use_case.dart';
import 'package:soccer/helpers/fcm_utils.dart';
import 'package:soccer/presentation/application/app_session.dart';

@lazySingleton
class NotificationRegistrationService {
  NotificationRegistrationService({
    required AppUseCase useCase,
    required AppSessionCubit sessionCubit,
    required FcmUtils fcmUtils,
  }) : _useCase = useCase,
       _sessionCubit = sessionCubit,
       _fcmUtils = fcmUtils;

  final AppUseCase _useCase;
  final AppSessionCubit _sessionCubit;
  final FcmUtils _fcmUtils;

  StreamSubscription<AuthSessionData?>? _sessionSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  bool _started = false;
  bool _registering = false;

  /// Bat dau lang nghe session/token de app tu dang ky FCM khi co user.
  void start() {
    if (_started) {
      return;
    }

    _started = true;
    registerCurrentDeviceIfLoggedIn();

    _sessionSubscription = _sessionCubit.stream.listen((session) {
      if (session != null) {
        registerCurrentDeviceIfLoggedIn();
      }
    });

    _tokenRefreshSubscription = _fcmUtils.onTokenRefresh.listen((_) {
      registerCurrentDeviceIfLoggedIn();
    });
  }

  /// Gui deviceId/deviceName/firebaseToken len backend neu app da dang nhap.
  Future<void> registerCurrentDeviceIfLoggedIn() async {
    if (_registering || _sessionCubit.state == null) {
      return;
    }

    _registering = true;
    try {
      final request = await _fcmUtils.buildInitAppRequest();
      if (request == null) {
        return;
      }

      await _useCase.notifications.initApp(request);
      debugPrint('Init app notification success');
    } catch (error) {
      debugPrint('Init app notification failed: $error');
    } finally {
      _registering = false;
    }
  }

  Future<void> dispose() async {
    await _sessionSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
  }
}
