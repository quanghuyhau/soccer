import 'package:flutter_test/flutter_test.dart';
import 'package:soccer/core/network/recorder/curl_builder.dart';
import 'package:soccer/core/network/recorder/traffic_masking.dart';

void main() {
  group('TrafficMasking', () {
    test('masks sensitive headers case-insensitively', () {
      final masked = TrafficMasking.maskHeaders({
        'Authorization': 'Bearer super-secret-token',
        'Cookie': 'session=xyz',
        'Content-Type': 'application/json',
        'X-Signature': 'abc123',
      });

      expect(masked['Authorization'], TrafficMasking.redacted);
      expect(masked['Cookie'], TrafficMasking.redacted);
      expect(masked['X-Signature'], TrafficMasking.redacted);
      expect(masked['Content-Type'], 'application/json');
    });

    test('masks sensitive query parameters in URL', () {
      final uri = Uri.parse(
        'https://api.example.com/v1/auth?token=abc&otp=123456&page=1',
      );
      final maskedUrl = TrafficMasking.maskUrl(uri);

      expect(maskedUrl, contains('page=1'));
      expect(maskedUrl, isNot(contains('abc')));
      expect(maskedUrl, isNot(contains('123456')));
    });

    test('masks nested sensitive JSON fields and formats cURL safely', () {
      final maskedBody = TrafficMasking.maskBody(
        {
          'username': 'player1',
          'password': 'my-password',
          'auth': {
            'refresh_token': 'ref-999',
            'pin': '4321',
          },
        },
        prettyPrint: false,
      );

      expect(maskedBody, isNotNull);
      expect(maskedBody, contains('player1'));
      expect(maskedBody, isNot(contains('my-password')));
      expect(maskedBody, isNot(contains('ref-999')));
      expect(maskedBody, isNot(contains('4321')));

      final curl = CurlBuilder.build(
        method: 'POST',
        maskedUrl: 'https://api.example.com/v1/login',
        maskedHeaders: {'Authorization': TrafficMasking.redacted},
        maskedBody: maskedBody,
      );

      expect(curl, contains("curl -X POST 'https://api.example.com/v1/login'"));
      expect(curl, contains(TrafficMasking.redacted));
    });
  });
}
