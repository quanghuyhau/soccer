import 'package:logger/logger.dart' as pkg_logger;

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

/// Development sink backed by `package:logger` (`PrettyPrinter`) for colored,
/// easy-to-read console output (`logger.i`, `logger.d`, `logger.w`, `logger.e`).
/// Never logs raw exception messages—only optional exception type names.
class ConsoleLogSink implements LogSink {
  ConsoleLogSink({pkg_logger.Logger? logger})
      : _logger = logger ??
            pkg_logger.Logger(
              printer: pkg_logger.PrettyPrinter(
                methodCount: 0,
                errorMethodCount: 0,
                lineLength: 100,
                colors: true,
                printEmojis: true,
                dateTimeFormat: pkg_logger.DateTimeFormat.onlyTimeAndSinceStart,
              ),
            );

  final pkg_logger.Logger _logger;

  @override
  void write({
    required LogLevel level,
    required String tag,
    required String message,
    String? errorType,
  }) {
    final suffix = errorType != null ? '\nErrorType: $errorType' : '';
    final payload = '[$tag] $message$suffix';

    switch (level) {
      case LogLevel.verbose:
        _logger.t(payload);
      case LogLevel.debug:
        _logger.d(payload);
      case LogLevel.info:
        _logger.i(payload);
      case LogLevel.warn:
        _logger.w(payload);
      case LogLevel.error:
        _logger.e(payload);
    }
  }
}
