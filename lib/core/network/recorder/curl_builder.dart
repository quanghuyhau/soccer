/// Builds a copy-pasteable cURL command from already-masked HTTP traffic data.
class CurlBuilder {
  const CurlBuilder._();

  static String build({
    required String method,
    required String maskedUrl,
    required Map<String, String> maskedHeaders,
    String? maskedBody,
  }) {
    final buffer = StringBuffer()
      ..write('curl -X ${method.toUpperCase()} ')
      ..write("'${_escapeSingleQuotes(maskedUrl)}'");

    for (final entry in maskedHeaders.entries) {
      if (entry.value.isEmpty) continue;
      buffer.write(
        " \\\n  -H '${_escapeSingleQuotes(entry.key)}: ${_escapeSingleQuotes(entry.value)}'",
      );
    }

    if (maskedBody != null && maskedBody.isNotEmpty) {
      buffer.write(" \\\n  -d '${_escapeSingleQuotes(maskedBody)}'");
    }

    return buffer.toString();
  }

  static String _escapeSingleQuotes(String input) =>
      input.replaceAll("'", r"'\''");
}
