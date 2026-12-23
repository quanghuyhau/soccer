import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/logging/app_log.dart';
import 'core/logging/console_log_sink.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register dependencies and eagerly validate AppConfig on startup.
  await configureDependencies();
  final config = sl<AppConfig>();

  // Install log sinks only when debug tools are enabled; empty list in production.
  AppLog.install(
    config.debugToolsEnabled ? [ConsoleLogSink()] : const [],
  );

  runApp(const SoccerApp());
}
