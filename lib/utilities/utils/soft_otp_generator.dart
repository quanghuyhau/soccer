import 'dart:convert';

import 'package:crypto/crypto.dart';

class SoftOtpGenerator {
  const SoftOtpGenerator._();

  static String generate({
    required String secret,
    required String purpose,
    required String transactionId,
    required int digits,
    required int periodSeconds,
    DateTime? now,
  }) {
    final time = now ?? DateTime.now();
    final window = time.toUtc().millisecondsSinceEpoch ~/ 1000 ~/ periodSeconds;

    return generateForWindow(
      secret: secret,
      purpose: purpose,
      transactionId: transactionId,
      window: window,
      digits: digits,
    );
  }

  static String generateForWindow({
    required String secret,
    required String purpose,
    required String transactionId,
    required int window,
    required int digits,
  }) {
    final key = base64Url.decode(base64Url.normalize(secret));
    final payload = '$purpose|$transactionId|$window';
    final hmac = Hmac(sha256, key).convert(utf8.encode(payload)).bytes;
    final offset = hmac.last & 0x0f;
    final binary =
        ((hmac[offset] & 0x7f) << 24) |
        ((hmac[offset + 1] & 0xff) << 16) |
        ((hmac[offset + 2] & 0xff) << 8) |
        (hmac[offset + 3] & 0xff);
    final modulo = _pow10(digits);

    return (binary % modulo).toString().padLeft(digits, '0');
  }

  static int _pow10(int digits) {
    var value = 1;
    for (var index = 0; index < digits; index++) {
      value *= 10;
    }
    return value;
  }
}
