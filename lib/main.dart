import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'package:soccer/data/data_source/services/device_identity_provider.dart';
import 'package:soccer/di/di.dart';
import 'package:soccer/helpers/fcm_utils.dart';
import 'package:soccer/helpers/notification_registration_service.dart';
import 'package:soccer/presentation/application/application.dart';
import 'package:soccer/utilities/utils/app_utils.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  configureDependencies();
  await Utils.initSystemInfo(getIt<DeviceIdentityProvider>());
  await getIt<FcmUtils>().initialize();
  getIt<NotificationRegistrationService>().start();
  runApp(const SoccerApp());
}
