import 'dart:convert';

import 'package:dio/dio.dart';

import '../../logging/app_log.dart';
import '../request_signer.dart';

final _log = AppLog.withTag('Signing');

/// Inner interceptor signing every actual outgoing attempt with a fresh
/// timestamp and nonce. If signing fails, rejects with [SigningException]
/// so the request is neither sent nor retried.
class SigningInterceptor extends Interceptor {
  SigningInterceptor(this._signer);

  final RequestSigner _signer;

  static const String signingExtraKey = '_request_signing';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final signing = options.extra[signingExtraKey] as RequestSigning? ??
        RequestSigning.none;

    if (signing == RequestSigning.none) {
      handler.next(options);
      return;
    }

    try {
      final body = _serializeBody(options.data);
      final signed = await _signer.sign(
        method: options.method,
        path: options.path,
        queryParameters: options.queryParameters,
        serializedBody: body,
        signing: signing,
      );

      options.headers['X-Signature'] = signed.signature;
      options.headers['X-Signature-Timestamp'] = signed.timestamp;
      options.headers['X-Signature-Nonce'] = signed.nonce;
      options.headers['X-Key-Id'] = signed.keyId;
      if (signed.signedFields.isNotEmpty) {
        options.headers['X-Signature-Fields'] = signed.signedFields.join(',');
      }

      handler.next(options);
    } catch (e) {
      _log.e(() => 'Request signing failed; aborting request', error: e);
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          error: const SigningException(),
        ),
      );
    }
  }

  String? _serializeBody(Object? data) {
    if (data == null) return null;
    if (data is String) return data;
    return jsonEncode(data);
  }
}
