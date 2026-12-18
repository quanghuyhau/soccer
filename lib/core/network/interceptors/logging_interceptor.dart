import 'dart:convert';

import 'package:dio/dio.dart';

import '../recorder/curl_builder.dart';
import '../recorder/http_traffic_recorder.dart';
import '../recorder/traffic_masking.dart';

/// Innermost interceptor measuring actual request duration, masking sensitive
/// data, building cURL, and forwarding snapshots to [HttpTrafficRecorder].
class TrafficLoggingInterceptor extends Interceptor {
  TrafficLoggingInterceptor({
    required HttpTrafficRecorder recorder,
    this.includeRawSecretsInCurl = false,
  }) : _recorder = recorder;

  final HttpTrafficRecorder _recorder;
  final bool includeRawSecretsInCurl;

  static const String _stopwatchKey = '_traffic_stopwatch';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_stopwatchKey] = Stopwatch()..start();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _record(
      requestOptions: response.requestOptions,
      statusCode: response.statusCode,
      responseData: response.data,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _record(
      requestOptions: err.requestOptions,
      statusCode: err.response?.statusCode,
      responseData: err.response?.data,
      errorType: err.error?.runtimeType.toString() ?? err.type.name,
    );
    handler.next(err);
  }

  void _record({
    required RequestOptions requestOptions,
    required int? statusCode,
    required Object? responseData,
    String? errorType,
  }) {
    final stopwatch = requestOptions.extra[_stopwatchKey] as Stopwatch?;
    stopwatch?.stop();
    final durationMs = stopwatch?.elapsedMilliseconds ?? 0;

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
        includeRawSecretsInCurl ? requestOptions.uri.toString() : maskedUrl;
    final curlHeaders = includeRawSecretsInCurl
        ? {
            for (final entry in requestOptions.headers.entries)
              entry.key: entry.value?.toString() ?? '',
          }
        : maskedHeaders;
    final curlBody = includeRawSecretsInCurl
        ? _encodeRawBody(requestOptions.data)
        : compactRequestBody;

    final curl = CurlBuilder.build(
      method: requestOptions.method,
      maskedUrl: curlUrl,
      maskedHeaders: curlHeaders,
      maskedBody: curlBody,
    );

    _recorder.record(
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
}
