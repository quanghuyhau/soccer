import 'package:dio/dio.dart';

import '../common/app_error.dart';
import '../common/app_result.dart';
import '../common/global_error_bus.dart';
import '../logging/app_log.dart';
import 'bearer_token_source.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/signing_interceptor.dart';
import 'recorder/http_traffic_recorder.dart';
import 'request_signer.dart';

final _log = AppLog.withTag('ApiClient');

/// Single gateway for all HTTP API calls.
/// Cross-cutting HTTP concerns are cleanly separated into dedicated interceptors:
/// 1. [AuthInterceptor]           — Bearer token + single-flight 401 refresh
/// 2. [RetryInterceptor]          — Exponential backoff retry (429 / 5xx / network)
/// 3. [SigningInterceptor]        — Re-signs each actual attempt (fresh timestamp & nonce)
/// 4. [TrafficLoggingInterceptor] — Measures duration, masks data, builds cURL & logs
class ApiClient {
  ApiClient(
    this._dio, {
    BearerTokenSource? tokenSource,
    RequestSigner? requestSigner,
    HttpTrafficRecorder? trafficRecorder,
    GlobalErrorBus? globalErrorBus,
    bool includeRawSecretsInCurl = false,
  }) : _globalErrorBus = globalErrorBus {
    if (tokenSource != null) {
      _dio.interceptors.add(
        AuthInterceptor(dio: _dio, tokenSource: tokenSource),
      );
    }
    _dio.interceptors.add(RetryInterceptor(dio: _dio));
    if (requestSigner != null) {
      _dio.interceptors.add(SigningInterceptor(requestSigner));
    }
    if (trafficRecorder != null) {
      _dio.interceptors.add(
        TrafficLoggingInterceptor(
          recorder: trafficRecorder,
          includeRawSecretsInCurl: includeRawSecretsInCurl,
        ),
      );
    }
  }

  final Dio _dio;
  final GlobalErrorBus? _globalErrorBus;

  static const Set<String> _reservedHeaderNames = {
    'authorization',
    'content-type',
    'x-signature',
    'x-signature-timestamp',
    'x-signature-nonce',
    'x-signature-fields',
    'x-key-id',
  };

  Future<AppResult<T>> get<T>(
    String path, {
    required T Function(Object? json) parser,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) =>
      _call(
        method: 'GET',
        path: path,
        parser: parser,
        queryParameters: queryParameters,
        headers: headers,
        authenticated: authenticated,
        signing: signing,
        cancelToken: cancelToken,
      );

  Future<AppResult<T>> post<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) =>
      _call(
        method: 'POST',
        path: path,
        parser: parser,
        body: body,
        queryParameters: queryParameters,
        headers: headers,
        authenticated: authenticated,
        signing: signing,
        cancelToken: cancelToken,
      );

  Future<AppResult<T>> put<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) =>
      _call(
        method: 'PUT',
        path: path,
        parser: parser,
        body: body,
        queryParameters: queryParameters,
        headers: headers,
        authenticated: authenticated,
        signing: signing,
        cancelToken: cancelToken,
      );

  Future<AppResult<T>> delete<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) =>
      _call(
        method: 'DELETE',
        path: path,
        parser: parser,
        body: body,
        queryParameters: queryParameters,
        headers: headers,
        authenticated: authenticated,
        signing: signing,
        cancelToken: cancelToken,
      );

  Future<AppResult<T>> _call<T>({
    required String method,
    required String path,
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    required bool authenticated,
    required RequestSigning signing,
    CancelToken? cancelToken,
  }) async {
    _requireRelativePath(path);

    final options = Options(
      method: method,
      headers: _stripReservedHeaders(headers),
      followRedirects: false,
      extra: {
        AuthInterceptor.authenticatedExtraKey: authenticated,
        SigningInterceptor.signingExtraKey: signing,
      },
    );

    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

      try {
        return Success(parser(response.data));
      } catch (e) {
        _log.e(() => 'Response JSON parsing failed', error: e);
        return _fail(const UnknownError());
      }
    } on DioException catch (e) {
      return _fail(_mapDioException(e));
    } catch (e) {
      _log.e(() => 'Unexpected error in ApiClient', error: e);
      return _fail(const UnknownError());
    }
  }

  Failure<T> _fail<T>(AppError error) {
    _globalErrorBus?.emitIfGlobal(error);
    return Failure(error);
  }

  void _requireRelativePath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('/') ||
        trimmed.startsWith('//') ||
        trimmed.contains('://')) {
      throw ArgumentError(
        'API path must be relative without leading slash or host, got: "$path"',
      );
    }
  }

  Map<String, String> _stripReservedHeaders(Map<String, String>? headers) {
    if (headers == null || headers.isEmpty) return const {};
    final cleaned = <String, String>{};
    for (final entry in headers.entries) {
      if (_reservedHeaderNames.contains(entry.key.toLowerCase())) {
        _log.w(() => 'Stripped reserved caller header: ${entry.key}');
        continue;
      }
      cleaned[entry.key] = entry.value;
    }
    return cleaned;
  }

  AppError _mapDioException(DioException e) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout =>
        const TimeoutError(),
      DioExceptionType.badCertificate => const SecureConnectionError(),
      DioExceptionType.connectionError => const NetworkError(),
      DioExceptionType.badResponse => switch (e.response?.statusCode) {
          401 => const UnauthorizedError(),
          final int code => HttpError(
              statusCode: code,
              code: _extractBusinessCode(e.response?.data),
              retryAfterSeconds: _parseRetryAfter(e.response?.headers),
            ),
          null => const UnknownError(),
        },
      DioExceptionType.cancel || DioExceptionType.unknown =>
        const UnknownError(),
    };
  }

  String? _extractBusinessCode(Object? data) {
    if (data is Map<String, dynamic>) {
      final code = data['code'] ?? data['error_code'];
      if (code != null) return code.toString();
    }
    return null;
  }

  int? _parseRetryAfter(Headers? headers) {
    final raw = headers?.value('retry-after');
    if (raw == null) return null;
    return int.tryParse(raw.trim());
  }
}
