import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/data/data_source/services/device_identity_provider.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/utilities/utils/app_utils.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background message: ${message.messageId}');
}

@lazySingleton
class FcmUtils {
  FcmUtils(this._deviceIdentityProvider);

  static const channelId = 'booking_notifications';
  static const channelName = 'Booking notifications';
  static const channelDescription =
      'Thong bao dat san va cap nhat trang thai booking';
  final DeviceIdentityProvider _deviceIdentityProvider;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Khoi tao FCM/local notification 1 lan khi app start.
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _handleLocalNotificationTap,
    );

    await _createAndroidNotificationChannel();
    await _requestNotificationPermission();
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleFirebaseNotificationTap);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleFirebaseNotificationTap(initialMessage);
    }

    _initialized = true;
  }

  /// Tao request gui len /api/init-app de backend luu token cua may hien tai.
  Future<InitAppRequest?> buildInitAppRequest() async {
    final firebaseToken = await FirebaseMessaging.instance.getToken();
    if (firebaseToken == null || firebaseToken.isEmpty) {
      debugPrint('FCM token is empty. Skip init-app.');
      return null;
    }

    final deviceId = await _deviceIdentityProvider.getOrCreateDeviceId();

    return InitAppRequest(
      deviceId: deviceId,
      deviceName: Utils.deviceName,
      firebaseToken: firebaseToken,
      version: Utils.appVersion,
      channelApp: 'QR68',
      model: Utils.deviceName,
      platform: Utils.platform.toUpperCase(),
      publicKey: Utils.generatePublicKeyBase64(),
    );
  }

  /// Lang nghe khi Firebase doi token moi, vi token cu co the mat hieu luc.
  Stream<String> get onTokenRefresh =>
      FirebaseMessaging.instance.onTokenRefresh;

  Future<void> _createAndroidNotificationChannel() async {
    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> _requestNotificationPermission() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final android = notification?.android;

    if (notification == null) {
      debugPrint('FCM data message: ${message.data}');
      return;
    }

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          icon: android?.smallIcon,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: message.data.toString(),
    );
  }

  void _handleFirebaseNotificationTap(RemoteMessage message) {
    debugPrint('FCM notification tapped: ${message.data}');
  }

  void _handleLocalNotificationTap(NotificationResponse response) {
    debugPrint('Local notification tapped: ${response.payload}');
  }
}
