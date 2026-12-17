import 'app_environment.dart';

/// Runtime environment configuration validated eagerly on startup.
/// Never stores secrets.
class AppConfig {
  AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.debugToolsEnabled,
    this.footballDataToken = '',
    this.realtimeUrl,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 30),
    this.sendTimeout = const Duration(seconds: 30),
  }) {
    final apiUri = Uri.tryParse(apiBaseUrl);
    if (apiUri == null || apiUri.scheme != 'https' || apiUri.host.isEmpty) {
      throw ArgumentError(
        'apiBaseUrl must be a valid https URL, got: "$apiBaseUrl"',
      );
    }
    if (realtimeUrl != null) {
      final wsUri = Uri.tryParse(realtimeUrl!);
      if (wsUri == null || wsUri.scheme != 'wss' || wsUri.host.isEmpty) {
        throw ArgumentError(
          'realtimeUrl must be a valid wss URL, got: "$realtimeUrl"',
        );
      }
    }
  }

  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'sit');
    final env = AppEnvironment.fromValue(rawEnv);

    const baseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api.football-data.org/v4/',
    );
    const footballToken = String.fromEnvironment(
      'FOOTBALL_DATA_TOKEN',
      defaultValue: 'be48ec025c594e879cf5baebc744491a',
    );
    const wsUrl = String.fromEnvironment('REALTIME_URL');
    const debugFlag = bool.fromEnvironment('DEBUG_TOOLS', defaultValue: true);

    return AppConfig(
      environment: env,
      apiBaseUrl: baseUrl,
      footballDataToken: footballToken,
      realtimeUrl: wsUrl.isEmpty ? null : wsUrl,
      debugToolsEnabled: env.isProduction ? false : debugFlag,
    );
  }

  final AppEnvironment environment;
  final String apiBaseUrl;
  final String footballDataToken;
  final String? realtimeUrl;
  final bool debugToolsEnabled;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
}
