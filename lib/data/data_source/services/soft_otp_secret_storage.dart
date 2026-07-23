import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

class SoftOtpSecretData {
  const SoftOtpSecretData({
    required this.deviceId,
    required this.secret,
    required this.digits,
    required this.periodSeconds,
  });

  final String deviceId;
  final String secret;
  final int digits;
  final int periodSeconds;
}

@lazySingleton
class SoftOtpSecretStorage {
  const SoftOtpSecretStorage(this._storage);

  static const _deviceIdKey = 'soft_otp_device_id';
  static const _secretKey = 'soft_otp_secret';
  static const _digitsKey = 'soft_otp_digits';
  static const _periodSecondsKey = 'soft_otp_period_seconds';

  final FlutterSecureStorage _storage;

  Future<String> getOrCreateDeviceId() async {
    final savedDeviceId = await _storage.read(key: _deviceIdKey);
    if (savedDeviceId != null && savedDeviceId.isNotEmpty) {
      return savedDeviceId;
    }

    final deviceId = _createDeviceId();
    await _storage.write(key: _deviceIdKey, value: deviceId);
    return deviceId;
  }

  Future<SoftOtpSecretData?> readSecret() async {
    final deviceId = await _storage.read(key: _deviceIdKey);
    final secret = await _storage.read(key: _secretKey);

    if (deviceId == null ||
        deviceId.isEmpty ||
        secret == null ||
        secret.isEmpty) {
      return null;
    }

    final digits =
        int.tryParse(await _storage.read(key: _digitsKey) ?? '') ?? 6;
    final periodSeconds =
        int.tryParse(await _storage.read(key: _periodSecondsKey) ?? '') ?? 30;

    return SoftOtpSecretData(
      deviceId: deviceId,
      secret: secret,
      digits: digits,
      periodSeconds: periodSeconds,
    );
  }

  Future<void> saveSecret({
    required String deviceId,
    required String secret,
    required int digits,
    required int periodSeconds,
  }) async {
    await _storage.write(key: _deviceIdKey, value: deviceId);
    await _storage.write(key: _secretKey, value: secret);
    await _storage.write(key: _digitsKey, value: digits.toString());
    await _storage.write(
      key: _periodSecondsKey,
      value: periodSeconds.toString(),
    );
  }

  String _createDeviceId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    String hex(int byte) => byte.toRadixString(16).padLeft(2, '0');
    final value = bytes.map(hex).join();

    return 'DEVICE_${value.substring(0, 8)}'
        '-${value.substring(8, 12)}'
        '-${value.substring(12, 16)}'
        '-${value.substring(16, 20)}'
        '-${value.substring(20)}';
  }
}
