import '../../logging/app_log.dart';
import 'http_traffic_recorder.dart';

final _httpLog = AppLog.withTag('HTTP');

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
    _httpLog.w(() => entry.curlCommand);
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
