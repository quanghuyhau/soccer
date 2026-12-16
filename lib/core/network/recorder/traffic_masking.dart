import 'dart:convert';

/// Masks sensitive headers, query parameters, and JSON fields BEFORE traffic data
/// leaves `core/network`. Truncation always happens AFTER masking so partial
/// secrets can never leak.
class TrafficMasking {
  const TrafficMasking._();

  static const String redacted = '***REDACTED***';
  static const int defaultMaxBodyLength = 4096;

  static const Set<String> _sensitiveHeaderNames = {
    'authorization',
    'cookie',
    'set-cookie',
    'proxy-authorization',
    'x-api-key',
    'x-auth-token',
    'x-signature',
  };

  static const Set<String> _sensitiveFieldKeywords = {
    'password',
    'passwd',
    'pwd',
    'token',
    'access_token',
    'refresh_token',
    'id_token',
    'secret',
    'pin',
    'otp',
    'cvv',
    'cvc',
    'private_key',
    'card_number',
  };

  static Map<String, String> maskHeaders(Map<String, dynamic> headers) {
    final result = <String, String>{};
    for (final entry in headers.entries) {
      final key = entry.key;
      if (_sensitiveHeaderNames.contains(key.toLowerCase())) {
        result[key] = redacted;
      } else {
        result[key] = entry.value?.toString() ?? '';
      }
    }
    return result;
  }

  static String maskUrl(Uri uri) {
    if (uri.queryParameters.isEmpty) return uri.toString();
    final maskedParams = <String, String>{};
    for (final entry in uri.queryParameters.entries) {
      maskedParams[entry.key] =
          _isSensitiveKey(entry.key) ? redacted : entry.value;
    }
    return uri.replace(queryParameters: maskedParams).toString();
  }

  static String? maskBody(
    Object? body, {
    bool prettyPrint = true,
    int maxLength = defaultMaxBodyLength,
  }) {
    if (body == null) return null;

    Object? parsed = body;
    if (body is String) {
      final trimmed = body.trim();
      if (trimmed.isEmpty) return null;
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          parsed = jsonDecode(trimmed);
        } catch (_) {
          return _truncate(trimmed, maxLength);
        }
      } else {
        return _truncate(trimmed, maxLength);
      }
    }

    final masked = _maskJsonValue(parsed);
    final encoded = prettyPrint
        ? const JsonEncoder.withIndent('  ').convert(masked)
        : jsonEncode(masked);
    return _truncate(encoded, maxLength);
  }

  static Object? _maskJsonValue(Object? value) {
    if (value is Map) {
      final result = <String, Object?>{};
      for (final entry in value.entries) {
        final key = entry.key.toString();
        if (_isSensitiveKey(key)) {
          result[key] = redacted;
        } else {
          result[key] = _maskJsonValue(entry.value);
        }
      }
      return result;
    }
    if (value is List) {
      return value.map(_maskJsonValue).toList(growable: false);
    }
    return value;
  }

  static bool _isSensitiveKey(String key) {
    final lower = key.toLowerCase();
    for (final keyword in _sensitiveFieldKeywords) {
      if (lower == keyword || lower.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    final omitted = value.length - maxLength;
    return '${value.substring(0, maxLength)}\n... [truncated $omitted chars]';
  }
}
