import '../common/app_result.dart';
import '../domain/data_resetter.dart';
import 'secure_key.dart';

/// Single gateway for sensitive key-value data (tokens, session metadata).
/// Only data-layer modules should depend on this interface.
abstract interface class SecurePreferenceStore implements DataResetter {
  Future<AppResult<T?>> get<T>(SecureKey<T> key);
  Future<AppResult<void>> put<T>(SecureKey<T> key, T value);
  Future<AppResult<void>> remove<T>(SecureKey<T> key);
  Future<AppResult<void>> clear();
}
