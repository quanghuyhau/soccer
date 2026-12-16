/// Structured domain/data errors without user-facing localized strings.
/// UI maps [AppError] -> [UiError] -> localized string at render time.
sealed class AppError {
  const AppError();

  /// Backend business error code if this is an [HttpError] with a code.
  String? get businessCode => switch (this) {
        HttpError(:final code) => code,
        _ => null,
      };
}

final class NetworkError extends AppError {
  const NetworkError();
}

final class SecureConnectionError extends AppError {
  const SecureConnectionError();
}

final class TimeoutError extends AppError {
  const TimeoutError();
}

final class UnauthorizedError extends AppError {
  const UnauthorizedError();
}

final class HttpError extends AppError {
  const HttpError({
    required this.statusCode,
    this.code,
    this.retryAfterSeconds,
  });

  final int statusCode;
  final String? code;
  final int? retryAfterSeconds;

  bool get isServerError => statusCode >= 500 && statusCode < 600;
}

/// Temporary storage/keystore error. Callers must NOT delete user data on this error.
final class StorageError extends AppError {
  const StorageError();
}

/// Data cannot be decrypted or is permanently corrupted.
/// Only this error authorizes callers to wipe and recreate the store.
final class CorruptedError extends AppError {
  const CorruptedError();
}

final class UnknownError extends AppError {
  const UnknownError();
}
