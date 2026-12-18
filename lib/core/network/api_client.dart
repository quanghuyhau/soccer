import 'dart:convert';

import 'package:dio/dio.dart';

import '../common/app_error.dart';
import '../common/app_result.dart';
import '../logging/app_log.dart';
import 'bearer_token_source.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/signing_interceptor.dart';
import 'recorder/curl_builder.dart';
import 'recorder/http_traffic_recorder.dart';
import 'recorder/traffic_masking.dart';
import 'request_signer.dart';

final _log = AppLog.withTag('ApiClient');

/// Single gateway for all HTTP API calls.
/// - Enforces relative paths so Bearer tokens can never leak to external hosts.
/// - Handles single-flight 401 token refresh (retries at most once).
/// - Installs Retry (outer) before Signing (inner).
/// - Records masked Request/cURL/Response traffic only when a recorder is attached.
class ApiClient {
  ApiClient(
    this._dio, {
    BearerTokenSource? tokenSource,
    RequestSigner? requestSigner,
    HttpTrafficRecorder? trafficRecorder,
    bool includeRawSecretsInCurl = false,
  })  : _tokenRefresher =
            tokenSource != null ? SingleFlightTokenRefresher(tokenSource) : null,
        _trafficRecorder = trafficRecorder,
        _includeRawSecretsInCurl = includeRawSecretsInCurl {
    _dio.interceptors.add(RetryInterceptor(dio: _dio));
    if (requestSigner != null) {
      _dio.interceptors.add(SigningInterceptor(requestSigner));
    }
  }

  final Dio _dio;
  final SingleFlightTokenRefresher? _tokenRefresher;
  final HttpTrafficRecorder? _trafficRecorder;
  final bool _includeRawSecretsInCurl;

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
  }) {
    return _call(
      method: 'GET',
      path: path,
      parser: parser,
      queryParameters: queryParameters,
      headers: headers,
      authenticated: authenticated,
      signing: signing,
      cancelToken: cancelToken,
    );
  }

  Future<AppResult<T>> post<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) {
    return _call(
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
  }

  Future<AppResult<T>> put<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) {
    return _call(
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
  }

  Future<AppResult<T>> delete<T>(
    String path, {
    required T Function(Object? json) parser,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    RequestSigning signing = RequestSigning.none,
    CancelToken? cancelToken,
  }) {
    return _call(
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
  }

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

    final sanitizedHeaders = _stripReservedHeaders(headers);
    final initialToken =
        authenticated ? await _tokenRefresher?.current() : null;

    final firstAttempt = await _sendRaw(
      method: method,
      path: path,
      body: body,
      queryParameters: queryParameters,
      headers: sanitizedHeaders,
      token: initialToken,
      signing: signing,
      cancelToken: cancelToken,
    );

    // Handle 401 single-flight token refresh and retry at most once.
    if (firstAttempt.statusCode == 401 &&
        authenticated &&
        initialToken != null &&
        _tokenRefresher != null) {
      final refreshed = await _tokenRefresher.refresh(initialToken);
      if (refreshed == null) {
        return const Failure(UnauthorizedError());
      }

      final retryAttempt = await _sendRaw(
        method: method,
        path: path,
        body: body,
        queryParameters: queryParameters,
        headers: sanitizedHeaders,
        token: refreshed,
        signing: signing,
        cancelToken: cancelToken,
      );
      return _finalizeResponse(retryAttempt, parser);
    }

    return _finalizeResponse(firstAttempt, parser);
  }

  Future<_RawAttempt> _sendRaw({
    required String method,
    required String path,
    Object? body,
    Map<String, dynamic>? queryParameters,
    required Map<String, String> headers,
    required BearerToken? token,
    required RequestSigning signing,
    CancelToken? cancelToken,
  }) async {
    final requestHeaders = <String, dynamic>{
      ...headers,
      if (token != null) 'Authorization': 'Bearer ${token.value}',
    };

    final options = Options(
      method: method,
      headers: requestHeaders,
      followRedirects: false,
      extra: {
        SigningInterceptor.signingExtraKey: signing,
      },
    );

    final stopwatch = Stopwatch()..start();
    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      stopwatch.stop();

      _recordTraffic(
        requestOptions: response.requestOptions,
        statusCode: response.statusCode,
        responseData: response.data,
        durationMs: stopwatch.elapsedMilliseconds,
      );

      return _RawAttempt.response(response);
    } on DioException catch (e) {
      stopwatch.stop();
      _recordTraffic(
        requestOptions: e.requestOptions,
        statusCode: e.response?.statusCode,
        responseData: e.response?.data,
        durationMs: stopwatch.elapsedMilliseconds,
        errorType: e.error?.runtimeType.toString() ?? e.type.name,
      );
      return _RawAttempt.dioError(e);
    } catch (e) {
      stopwatch.stop();
      _log.e(() => 'Unexpected error in ApiClient', error: e);
      return const _RawAttempt.error(UnknownError());
    }
  }

  AppResult<T> _finalizeResponse<T>(
    _RawAttempt attempt,
    T Function(Object? json) parser,
  ) {
    if (attempt.appError != null) {
      return Failure(attempt.appError!);
    }
    if (attempt.dioException != null) {
      return Failure(_mapDioException(attempt.dioException!));
    }

    final response = attempt.response!;
    final statusCode = response.statusCode ?? 0;

    if (statusCode >= 200 && statusCode < 300) {
      try {
        return Success(parser(response.data));
      } catch (e) {
        _log.e(() => 'Response JSON parsing failed', error: e);
        return const Failure(UnknownError());
      }
    }

    if (statusCode == 401) {
      return const Failure(UnauthorizedError());
    }

    return Failure(
      HttpError(
        statusCode: statusCode,
        code: _extractBusinessCode(response.data),
        retryAfterSeconds: _parseRetryAfter(response.headers),
      ),
    );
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

  void _recordTraffic({
    required RequestOptions requestOptions,
    required int? statusCode,
    required Object? responseData,
    required int durationMs,
    String? errorType,
  }) {
    final recorder = _trafficRecorder;
    if (recorder == null) return;

    final maskedUrl = TrafficMasking.maskUrl(requestOptions.uri);
    final maskedHeaders = TrafficMasking.maskHeaders(requestOptions.headers);
    final compactRequestBody = TrafficMasking.maskBody(
      requestOptions.data,
      prettyPrint: false,
    );
    final prettyRequestBody = TrafficMasking.maskBody(
      requestOptions.data,
      prettyPrint: true,
    );
    final prettyResponseBody = TrafficMasking.maskBody(
      responseData,
      prettyPrint: true,
    );

    final curlUrl =
        _includeRawSecretsInCurl ? requestOptions.uri.toString() : maskedUrl;
    final curlHeaders = _includeRawSecretsInCurl
        ? {
            for (final entry in requestOptions.headers.entries)
              entry.key: entry.value?.toString() ?? '',
          }
        : maskedHeaders;
    final curlBody = _includeRawSecretsInCurl
        ? _encodeRawBody(requestOptions.data)
        : compactRequestBody;

    final curl = CurlBuilder.build(
      method: requestOptions.method,
      maskedUrl: curlUrl,
      maskedHeaders: curlHeaders,
      maskedBody: curlBody,
    );

    recorder.record(
      HttpTrafficEntry(
        method: requestOptions.method,
        maskedUrl: maskedUrl,
        maskedHeaders: maskedHeaders,
        maskedRequestBody: prettyRequestBody,
        statusCode: statusCode,
        maskedResponseBody: prettyResponseBody,
        curlCommand: curl,
        durationMs: durationMs,
        errorType: errorType,
      ),
    );
  }

  String? _encodeRawBody(Object? body) {
    if (body == null) return null;
    if (body is String) {
      final trimmed = body.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (body is Map || body is List) {
      return jsonEncode(body);
    }
    return body.toString();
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

final class _RawAttempt {
  const _RawAttempt._({
    this.response,
    this.dioException,
    this.appError,
  });

  const _RawAttempt.response(Response<Object?> response)
      : this._(response: response);

  const _RawAttempt.dioError(DioException exception)
      : this._(dioException: exception);

  const _RawAttempt.error(AppError error) : this._(appError: error);

  final Response<Object?>? response;
  final DioException? dioException;
  final AppError? appError;

  int? get statusCode =>
      response?.statusCode ?? dioException?.response?.statusCode;
}
