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

/// Formats masked Request, cURL, and Response cleanly via `log.i(...)`.
class DebugLogTrafficRecorder implements HttpTrafficRecorder {
  const DebugLogTrafficRecorder();

  @override
  void record(HttpTrafficEntry entry) {
    _httpLog.i(() {
      final statusLabel = entry.statusCode != null
          ? '${entry.statusCode}'
          : 'ERROR (${entry.errorType ?? 'Unknown'})';

      final buffer = StringBuffer()
        ..writeln('┌──────────────────────── HTTP ────────────────────────')
        ..writeln('│ ${entry.method.toUpperCase()} ${entry.maskedUrl}')
        ..writeln('│ Status: $statusLabel  •  ${entry.durationMs}ms')
        ..writeln('├──────────────────────── cURL ────────────────────────');

      for (final line in entry.curlCommand.split('\n')) {
        buffer.writeln('│ $line');
      }

      if (entry.maskedRequestBody != null) {
        buffer.writeln('├────────────────────── Request ───────────────────────');
        for (final line in entry.maskedRequestBody!.split('\n')) {
          buffer.writeln('│ $line');
        }
      }

      if (entry.maskedResponseBody != null) {
        buffer.writeln('├────────────────────── Response ──────────────────────');
        for (final line in entry.maskedResponseBody!.split('\n')) {
          buffer.writeln('│ $line');
        }
      }

      buffer.write('└──────────────────────────────────────────────────────');
      return buffer.toString();
    });
  }
}
