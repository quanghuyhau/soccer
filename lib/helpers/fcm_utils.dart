import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:soccer/domain/entities/app_models.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background message: ${message.messageId}');
}

@lazySingleton
class FcmUtils {
  FcmUtils(this._secureStorage);

  static const channelId = 'booking_notifications';
  static const channelName = 'Booking notifications';
  static const channelDescription =
      'Thong bao dat san va cap nhat trang thai booking';
  static const _deviceIdKey = 'fcm_device_id';

  final FlutterSecureStorage _secureStorage;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();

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

    final deviceId = await _getOrCreateDeviceId();
    final packageInfo = await PackageInfo.fromPlatform();
    final deviceInfo = await _readDeviceInfo();

    return InitAppRequest(
      deviceId: deviceId,
      deviceName: deviceInfo.deviceName,
      firebaseToken: firebaseToken,
      platform: deviceInfo.platform,
      appVersion: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
      osVersion: deviceInfo.osVersion,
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

  Future<String> _getOrCreateDeviceId() async {
    final savedDeviceId = await _secureStorage.read(key: _deviceIdKey);
    if (savedDeviceId != null && savedDeviceId.isNotEmpty) {
      return savedDeviceId;
    }

    final generatedDeviceId = 'DEVICE_${_randomHex(24)}';
    await _secureStorage.write(key: _deviceIdKey, value: generatedDeviceId);
    return generatedDeviceId;
  }

  String _randomHex(int length) {
    final random = Random.secure();
    const chars = '0123456789abcdef';
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  Future<_DeviceSnapshot> _readDeviceInfo() async {
    if (Platform.isAndroid) {
      final android = await _deviceInfoPlugin.androidInfo;
      return _DeviceSnapshot(
        platform: 'ANDROID',
        deviceName: '${android.manufacturer} ${android.model}'.trim(),
        osVersion: 'Android ${android.version.release}',
      );
    }

    if (Platform.isIOS) {
      final ios = await _deviceInfoPlugin.iosInfo;
      return _DeviceSnapshot(
        platform: 'IOS',
        deviceName: '${ios.name} ${ios.model}'.trim(),
        osVersion: '${ios.systemName} ${ios.systemVersion}',
      );
    }

    return _DeviceSnapshot(
      platform: Platform.operatingSystem.toUpperCase(),
      deviceName: Platform.localHostname,
      osVersion: Platform.operatingSystemVersion,
    );
  }
}

class _DeviceSnapshot {
  const _DeviceSnapshot({
    required this.platform,
    required this.deviceName,
    required this.osVersion,
  });

  final String platform;
  final String deviceName;
  final String osVersion;
}
