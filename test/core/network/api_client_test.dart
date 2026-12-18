import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/common/app_result.dart';
import 'package:soccer/core/network/api_client.dart';
import 'package:soccer/core/network/bearer_token_source.dart';
import 'package:soccer/core/network/recorder/http_traffic_recorder.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeTokenSource implements BearerTokenSource {
  BearerToken _token = const BearerToken('expired-token');
  int refreshCalls = 0;

  @override
  Future<BearerToken?> current() async => _token;

  @override
  Future<BearerToken?> refresh(BearerToken rejected) async {
    refreshCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    _token = const BearerToken('fresh-token');
    return _token;
  }
}

class _CapturingRecorder implements HttpTrafficRecorder {
  final List<HttpTrafficEntry> entries = [];

  @override
  void record(HttpTrafficEntry entry) => entries.add(entry);
}

void main() {
  group('ApiClient', () {
    test('rejects non-relative path to prevent token leakage', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/v1'));
      final client = ApiClient(dio);

      expect(
        () => client.get<Object?>('/matches', parser: (json) => json),
        throwsArgumentError,
      );
      expect(
        () => client.get<Object?>(
          'https://evil.com/steal',
          parser: (json) => json,
        ),
        throwsArgumentError,
      );
    });

    test('single-flight refreshes token only once for concurrent 401s',
        () async {
      final tokenSource = _FakeTokenSource();
      final recorder = _CapturingRecorder();

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/v1/'))
        ..httpClientAdapter = _FakeAdapter((options) async {
          final auth = options.headers['Authorization']?.toString();
          if (auth == 'Bearer fresh-token') {
            return ResponseBody.fromString(
              jsonEncode({'ok': true}),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({'code': 'TOKEN_EXPIRED'}),
            401,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });

      final client = ApiClient(
        dio,
        tokenSource: tokenSource,
        trafficRecorder: recorder,
      );

      final results = await Future.wait([
        client.get<Map<String, dynamic>>(
          'matches',
          parser: (json) => json! as Map<String, dynamic>,
        ),
        client.get<Map<String, dynamic>>(
          'matches',
          parser: (json) => json! as Map<String, dynamic>,
        ),
        client.get<Map<String, dynamic>>(
          'matches',
          parser: (json) => json! as Map<String, dynamic>,
        ),
      ]);

      expect(tokenSource.refreshCalls, 1);
      for (final result in results) {
        expect(result, isA<Success<Map<String, dynamic>>>());
        expect(result.getOrNull()?['ok'], isTrue);
      }

      // Verify recorded cURL never leaks raw Bearer token.
      expect(recorder.entries, isNotEmpty);
      for (final entry in recorder.entries) {
        expect(entry.curlCommand, isNot(contains('expired-token')));
        expect(entry.curlCommand, isNot(contains('fresh-token')));
      }
    });

    test('includes raw token in cURL when includeRawSecretsInCurl is enabled',
        () async {
      final recorder = _CapturingRecorder();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/v4/'))
        ..httpClientAdapter = _FakeAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'matches': []}),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });

      final client = ApiClient(
        dio,
        trafficRecorder: recorder,
        includeRawSecretsInCurl: true,
      );

      final result = await client.get<Map<String, dynamic>>(
        'teams/66/matches',
        headers: const {'X-Auth-Token': 'real-api-token-123'},
        authenticated: false,
        parser: (json) => json! as Map<String, dynamic>,
      );

      expect(result, isA<Success<Map<String, dynamic>>>());
      expect(recorder.entries, hasLength(1));
      expect(
        recorder.entries.single.curlCommand,
        contains("-H 'X-Auth-Token: real-api-token-123'"),
      );
      expect(
        recorder.entries.single.maskedHeaders['X-Auth-Token'],
        '***REDACTED***',
      );
    });
  });
}
