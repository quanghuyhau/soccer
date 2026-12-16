import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../common/app_error.dart';
import '../common/app_result.dart';
import '../domain/data_resetter.dart';
import '../logging/app_log.dart';
import 'secure_key.dart';

final _log = AppLog.withTag('SecureStore');

/// Single gateway for sensitive key-value data (tokens, session metadata).
/// Only data-layer modules should depend on this interface.
abstract interface class SecurePreferenceStore implements DataResetter {
  Future<AppResult<T?>> get<T>(SecureKey<T> key);
  Future<AppResult<void>> put<T>(SecureKey<T> key, T value);
  Future<AppResult<void>> remove<T>(SecureKey<T> key);
  Future<AppResult<void>> clear();
}

@LazySingleton(as: SecurePreferenceStore)
class FlutterSecurePreferenceStore implements SecurePreferenceStore {
  FlutterSecurePreferenceStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<AppResult<T?>> get<T>(SecureKey<T> key) async {
    try {
      final raw = await _storage.read(key: key.storageKey);
      if (raw == null) return const Success(null);

      final decoded = key.decode(raw);
      if (decoded == null) {
        _log.w(() => 'Corrupted secure preference value for key ${key.name}');
        return const Failure(CorruptedError());
      }
      return Success(decoded);
    } on PlatformException catch (e) {
      return Failure(_classifyPlatformError(e));
    } catch (e) {
      _log.e(() => 'SecurePreferenceStore.get failed', error: e);
      return const Failure(StorageError());
    }
  }

  @override
  Future<AppResult<void>> put<T>(SecureKey<T> key, T value) async {
    try {
      await _storage.write(key: key.storageKey, value: key.encode(value));
      return const Success(null);
    } catch (e) {
      _log.e(() => 'SecurePreferenceStore.put failed', error: e);
      return const Failure(StorageError());
    }
  }

  @override
  Future<AppResult<void>> remove<T>(SecureKey<T> key) async {
    try {
      await _storage.delete(key: key.storageKey);
      return const Success(null);
    } catch (e) {
      _log.e(() => 'SecurePreferenceStore.remove failed', error: e);
      return const Failure(StorageError());
    }
  }

  @override
  Future<AppResult<void>> clear() async {
    try {
      await _storage.deleteAll();
      return const Success(null);
    } catch (e) {
      _log.e(() => 'SecurePreferenceStore.clear failed', error: e);
      return const Failure(StorageError());
    }
  }

  @override
  Future<void> reset() async {
    await _storage.deleteAll();
  }

  AppError _classifyPlatformError(PlatformException e) {
    final code = e.code.toLowerCase();
    // Distinguish permanent decryption/keystore corruption from transient storage issues.
    if (code.contains('badpadding') ||
        code.contains('aeadbadtag') ||
        code.contains('decryption') ||
        code.contains('corrupt')) {
      _log.w(() => 'Secure store reported decryption failure', error: e);
      return const CorruptedError();
    }
    _log.e(() => 'Secure store platform error', error: e);
    return const StorageError();
  }
}
