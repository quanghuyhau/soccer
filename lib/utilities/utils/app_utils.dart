import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

import 'package:soccer/data/data_source/services/device_identity_provider.dart';

export 'package:soccer/utilities/utils/app_formatters.dart';

class Utils {
  const Utils._();

  static late final String deviceId;
  static late final PackageInfo packageInfo;
  static late final AndroidDeviceInfo androidInfo;
  static late final IosDeviceInfo iosDeviceInfo;

  static const android = 'Android';
  static const ios = 'iOS';
  static const _uuid = Uuid();

  static Future<void> initSystemInfo(
    DeviceIdentityProvider deviceIdentityProvider,
  ) async {
    deviceId = await deviceIdentityProvider.getOrCreateDeviceId();

    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      androidInfo = await deviceInfo.androidInfo;
    }
    if (Platform.isIOS) {
      iosDeviceInfo = await deviceInfo.iosInfo;
    }

    packageInfo = await PackageInfo.fromPlatform();
  }

  static String get platform => Platform.isIOS ? ios : android;

  static String get deviceName =>
      Platform.isIOS ? iosDeviceInfo.name : androidInfo.model;

  static String get appVersion =>
      '${packageInfo.version}(${packageInfo.buildNumber})';

  static String get osName => Platform.isIOS
      ? iosDeviceInfo.systemVersion
      : 'Android ${androidInfo.version.release} (SDK ${androidInfo.version.sdkInt})';

  static String generateRequestId() => _uuid.v4();

  static String generatePublicKeyBase64() {
    final random = Random.secure();
    final bytes = List<int>.generate(256, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  static bool isValidPhoneNumber(String input) {
    final regex = RegExp(r'^0\d{9}$');
    return regex.hasMatch(input);
  }

  static bool isNotEmpty(String input) {
    return input.trim().isNotEmpty;
  }

  static void hideKeyboard(BuildContext context) {
    FocusScope.of(context).unfocus();
  }
}
