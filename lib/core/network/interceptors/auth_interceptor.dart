import 'package:dio/dio.dart';

import '../bearer_token_source.dart';

/// Dedicated interceptor for attaching Bearer tokens and handling single-flight
/// 401 token refresh (retries at most once per request).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required BearerTokenSource tokenSource,
  })  : _dio = dio,
        _refresher = SingleFlightTokenRefresher(tokenSource);

  final Dio _dio;
  final SingleFlightTokenRefresher _refresher;

  static const String authenticatedExtraKey = '_authenticated';
  static const String _attachedTokenKey = '_attached_bearer_token';
  static const String _authRetriedKey = '_auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final authenticated = options.extra[authenticatedExtraKey] as bool? ?? true;
    if (!authenticated) {
      handler.next(options);
      return;
    }

    // If this is a 401 retry, Authorization header was already updated.
    if (options.extra[_authRetriedKey] == true) {
      handler.next(options);
      return;
    }

    final token = await _refresher.current();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer ${token.value}';
      options.extra[_attachedTokenKey] = token;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final statusCode = err.response?.statusCode;
    final authenticated = options.extra[authenticatedExtraKey] as bool? ?? true;
    final alreadyRetried = options.extra[_authRetriedKey] == true;
    final rejectedToken = options.extra[_attachedTokenKey] as BearerToken?;

    if (statusCode != 401 ||
        !authenticated ||
        alreadyRetried ||
        rejectedToken == null) {
      handler.next(err);
      return;
    }

    final refreshed = await _refresher.refresh(rejectedToken);
    if (refreshed == null) {
      handler.next(err);
      return;
    }

    final retryOptions = options.copyWith(
      headers: {
        ...options.headers,
        'Authorization': 'Bearer ${refreshed.value}',
      },
      extra: {
        ...options.extra,
        _attachedTokenKey: refreshed,
        _authRetriedKey: true,
      },
    );

    try {
      final response = await _dio.fetch<Object?>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }
}
