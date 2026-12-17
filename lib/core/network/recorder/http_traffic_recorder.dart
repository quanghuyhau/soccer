import '../../logging/app_log.dart';

final _httpLog = AppLog.withTag('HTTP');

/// Immutable, already-masked HTTP traffic snapshot.
final class HttpTrafficEntry {
  const HttpTrafficEntry({
    required this.method,
    required this.maskedUrl,
    required this.maskedHeaders,
    required this.curlCommand,
    required this.durationMs,
    this.maskedRequestBody,
    this.statusCode,
    this.maskedResponseBody,
    this.errorType,
  });

  final String method;
  final String maskedUrl;
  final Map<String, String> maskedHeaders;
  final String curlCommand;
  final int durationMs;
  final String? maskedRequestBody;
  final int? statusCode;
  final String? maskedResponseBody;
  final String? errorType;
}

/// Sink for HTTP traffic snapshots. Attached only when debug tools are enabled.
abstract interface class HttpTrafficRecorder {
  void record(HttpTrafficEntry entry);
}

/// Logs HTTP traffic via `package:logger`:
/// - cURL in yellow (`log.w`) so it stands out immediately for Postman copy.
/// - Request and Response in cyan/blue (`log.i`) as matching pairs.
class DebugLogTrafficRecorder implements HttpTrafficRecorder {
  const DebugLogTrafficRecorder();

  @override
  void record(HttpTrafficEntry entry) {
    _logCurl(entry);
    _logRequest(entry);
    _logResponse(entry);
  }

  void _logCurl(HttpTrafficEntry entry) {
    _httpLog.w(() => '${entry.curlCommand}');
  }

  void _logRequest(HttpTrafficEntry entry) {
    _httpLog.i(() {
      final buffer = StringBuffer()
        ..writeln('➡️ REQUEST: ${entry.method.toUpperCase()} ${entry.maskedUrl}');

      if (entry.maskedRequestBody != null) {
        buffer
          ..writeln('📦 Request Body:')
          ..writeln(entry.maskedRequestBody);
      }
      return buffer.toString().trimRight();
    });
  }

  void _logResponse(HttpTrafficEntry entry) {
    _httpLog.i(() {
      final isSuccess = entry.statusCode != null &&
          entry.statusCode! >= 200 &&
          entry.statusCode! < 300;
      final icon = isSuccess ? '✅' : '❌';
      final statusLabel = entry.statusCode != null
          ? '${entry.statusCode}'
          : 'ERROR (${entry.errorType ?? 'Unknown'})';

      final buffer = StringBuffer()
        ..writeln(
          '$icon RESPONSE [$statusLabel] (${entry.durationMs}ms) '
          '${entry.method.toUpperCase()} ${entry.maskedUrl}',
        );

      if (entry.maskedResponseBody != null) {
        buffer
          ..writeln('📥 Response Body:')
          ..writeln(entry.maskedResponseBody);
      }
      return buffer.toString().trimRight();
    });
  }
}
