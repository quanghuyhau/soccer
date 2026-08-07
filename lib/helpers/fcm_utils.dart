import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/domain/use_cases/notification_history_use_case.dart';
import 'package:soccer/utilities/utils/app_utils.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background message: ${message.messageId}');
}

@lazySingleton
class FcmUtils {
  FcmUtils(this._notificationHistoryUseCase);

  final NotificationHistoryUseCase _notificationHistoryUseCase;

  static const channelId = 'booking_notifications';
  static const channelName = 'Booking notifications';
  static const channelDescription =
      'Thong bao dat san va cap nhat trang thai booking';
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
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _handleFirebaseNotificationTap(message),
    );

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      await _handleFirebaseNotificationTap(initialMessage);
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

    return InitAppRequest(
      deviceId: Utils.deviceId,
      deviceName: Utils.deviceName,
      firebaseToken: firebaseToken,
      version: Utils.appVersion,
      channelApp: 'soccer',
      model: Utils.deviceName,
      platform: Utils.platform.toUpperCase(),
      // publicKey: Utils.generatePublicKeyBase64(),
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
    final title = notification?.title ?? _readString(message.data, 'title');
    final body = notification?.body ?? _readString(message.data, 'body');

    await _saveNotification(message, title: title, body: body);

    if (title == null && body == null) {
      debugPrint('FCM message without visible content: ${message.data}');
      return;
    }

    await _localNotifications.show(
      message.messageId?.hashCode ?? message.hashCode,
      title ?? 'Thông báo',
      body ?? '',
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
      payload: jsonEncode(message.data),
    );
  }

  Future<void> _handleFirebaseNotificationTap(RemoteMessage message) async {
    await _saveNotification(
      message,
      title: message.notification?.title ?? _readString(message.data, 'title'),
      body: message.notification?.body ?? _readString(message.data, 'body'),
      isRead: true,
    );
    debugPrint('FCM notification tapped: ${message.data}');
  }

  void _handleLocalNotificationTap(NotificationResponse response) {
    debugPrint('Local notification tapped: ${response.payload}');
  }

  Future<void> _saveNotification(
    RemoteMessage message, {
    String? title,
    String? body,
    bool isRead = false,
  }) async {
    try {
      await _notificationHistoryUseCase.saveNotification(
        NotificationHistoryItem(
          id: message.messageId ?? Utils.generateRequestId(),
          title: title ?? 'Thông báo',
          body: body ?? '',
          type:
              _readString(message.data, 'type') ??
              _readString(message.data, 'event') ??
              'UNKNOWN',
          bookingId:
              _readString(message.data, 'bookingId') ??
              _readString(message.data, 'booking_id'),
          payloadJson: jsonEncode(message.data),
          receivedAt: message.sentTime ?? DateTime.now(),
          isRead: isRead,
        ),
      );
      debugPrint('FCM notification saved to SQLite: ${message.messageId}');
    } catch (error) {
      debugPrint('Save FCM notification failed: $error');
    }
  }

  String? _readString(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }
}
