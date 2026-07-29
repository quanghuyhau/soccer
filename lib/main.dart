import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'package:soccer/di/di.dart';
import 'package:soccer/helpers/fcm_utils.dart';
import 'package:soccer/helpers/notification_registration_service.dart';
import 'package:soccer/presentation/application/application.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  configureDependencies();
  await getIt<FcmUtils>().initialize();
  getIt<NotificationRegistrationService>().start();
  runApp(const SoccerApp());
}
