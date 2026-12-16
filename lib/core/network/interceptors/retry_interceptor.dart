import 'dart:math' as math;

import 'package:dio/dio.dart';

import '../../logging/app_log.dart';
import '../request_signer.dart';

final _log = AppLog.withTag('Retry');

/// Outer interceptor retrying transient failures with exponential backoff.
/// Must be installed BEFORE [SigningInterceptor] so each retry receives a
/// fresh timestamp and nonce.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 8),
  }) : _dio = dio;

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;
  final Duration maxDelay;

  static const _retryCountKey = '_retry_count';
  static const _idempotentMethods = {'GET', 'PUT', 'DELETE', 'HEAD', 'OPTIONS'};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.error is SigningException) {
      handler.next(err);
      return;
    }

    final attempt = (err.requestOptions.extra[_retryCountKey] as int?) ?? 0;
    if (attempt >= maxRetries || !_shouldRetry(err)) {
      handler.next(err);
      return;
    }

    final nextAttempt = attempt + 1;
    final delayMs = math.min(
      baseDelay.inMilliseconds * math.pow(2, attempt).toInt(),
      maxDelay.inMilliseconds,
    );

    _log.w(
      () => 'Retrying ${err.requestOptions.method} ${err.requestOptions.path} '
          '($nextAttempt/$maxRetries) after ${delayMs}ms',
    );

    await Future<void>.delayed(Duration(milliseconds: delayMs));

    final retryOptions = err.requestOptions.copyWith(
      extra: {
        ...err.requestOptions.extra,
        _retryCountKey: nextAttempt,
      },
    );

    try {
      final response = await _dio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  bool _shouldRetry(DioException err) {
    final statusCode = err.response?.statusCode;
    // 429 Too Many Requests is safe to retry for any HTTP method.
    if (statusCode == 429) return true;

    final method = err.requestOptions.method.toUpperCase();
    final hasIdempotencyKey = err.requestOptions.headers.keys.any(
      (k) => k.toLowerCase() == 'idempotency-key',
    );
    final isSafeMethod =
        _idempotentMethods.contains(method) || hasIdempotencyKey;

    if (!isSafeMethod) return false;

    if (statusCode != null && statusCode >= 500 && statusCode < 600) {
      return true;
    }

    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        true,
      _ => false,
    };
  }
}
