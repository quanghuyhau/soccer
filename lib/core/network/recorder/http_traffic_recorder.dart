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
