enum LogLevel {
  verbose(500, 'V'),
  debug(700, 'D'),
  info(800, 'I'),
  warn(900, 'W'),
  error(1000, 'E');

  const LogLevel(this.priority, this.shortLabel);

  final int priority;
  final String shortLabel;
}

/// Sink destination for [AppLog]. Add new sinks without changing log call sites.
abstract interface class LogSink {
  void write({
    required LogLevel level,
    required String tag,
    required String message,
    String? errorType,
  });
}
