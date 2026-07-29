import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class DeviceIdentityProvider {
  const DeviceIdentityProvider(this._secureStorage);

  static const _deviceIdKey = 'fcm_device_id';

  final FlutterSecureStorage _secureStorage;

  Future<String> getOrCreateDeviceId() async {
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
}
