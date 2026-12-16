import 'log_sink.dart';

/// Single registration point for application logging.
/// In production, install an empty sink list so log lambdas are never evaluated.
class AppLog {
  const AppLog._();

  static List<LogSink> _sinks = const [];

  static void install(List<LogSink> sinks) {
    _sinks = List.unmodifiable(sinks);
  }

  static Logger withTag(String tag) => Logger._(tag);

  static bool get _hasSinks => _sinks.isNotEmpty;

  static void _dispatch({
    required LogLevel level,
    required String tag,
    required String Function() messageBuilder,
    Object? error,
  }) {
    if (!_hasSinks) return;
    final message = messageBuilder();
    final errorType = error?.runtimeType.toString();
    for (final sink in _sinks) {
      try {
        sink.write(
          level: level,
          tag: tag,
          message: message,
          errorType: errorType,
        );
      } catch (_) {
        // Sink failures must never crash callers.
      }
    }
  }
}

/// Tagged lazy logger. Messages are evaluated via closures only when sinks exist.
/// Never log tokens, passwords, user inputs, or raw exception messages.
class Logger {
  const Logger._(this.tag);

  final String tag;

  void v(String Function() message) =>
      AppLog._dispatch(level: LogLevel.verbose, tag: tag, messageBuilder: message);

  void d(String Function() message) =>
      AppLog._dispatch(level: LogLevel.debug, tag: tag, messageBuilder: message);

  void i(String Function() message) =>
      AppLog._dispatch(level: LogLevel.info, tag: tag, messageBuilder: message);

  void w(String Function() message, {Object? error}) => AppLog._dispatch(
        level: LogLevel.warn,
        tag: tag,
        messageBuilder: message,
        error: error,
      );

  void e(String Function() message, {Object? error}) => AppLog._dispatch(
        level: LogLevel.error,
        tag: tag,
        messageBuilder: message,
        error: error,
      );
}
