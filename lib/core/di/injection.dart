import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../app/config/app_config.dart';
import '../../features/live_ticker/domain/repositories/live_ticker_repository.dart';
import '../common/global_error_bus.dart';
import '../domain/data_resetter.dart';
import '../network/api_client.dart';
import '../network/recorder/debug_log_traffic_recorder.dart';
import '../realtime/realtime_client.dart';
import '../realtime/socket_realtime_client.dart';
import '../security/secure_preference_store.dart';
import 'injection.config.dart';

final sl = GetIt.instance;

/// Initializes auto-generated dependency registrations.
@InjectableInit()
Future<void> configureDependencies() async => sl.init();

/// Registers infrastructure and third-party dependencies for `injectable_generator`.
@module
abstract class RegisterModule {
  @lazySingleton
  AppConfig get appConfig => AppConfig.fromEnvironment();

  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );

  @lazySingleton
  Dio dio(AppConfig config) => Dio(
        BaseOptions(
          baseUrl: config.apiBaseUrl,
          connectTimeout: config.connectTimeout,
          receiveTimeout: config.receiveTimeout,
          sendTimeout: config.sendTimeout,
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

  @lazySingleton
  ApiClient apiClient(
    Dio dio,
    AppConfig config,
    GlobalErrorBus globalErrorBus,
  ) =>
      ApiClient(
        dio,
        globalErrorBus: globalErrorBus,
        trafficRecorder: config.debugToolsEnabled
            ? const DebugLogTrafficRecorder()
            : null,
        includeRawSecretsInCurl: config.debugToolsEnabled,
      );

  /// Dedicated ApiClient for Fantasy Premier League public API so relative-path
  /// isolation is preserved between different backend hosts.
  @Named('fplApiClient')
  @lazySingleton
  ApiClient fplApiClient(
    AppConfig config,
    GlobalErrorBus globalErrorBus,
  ) =>
      ApiClient(
        Dio(
          BaseOptions(
            baseUrl: 'https://fantasy.premierleague.com/api/',
            connectTimeout: config.connectTimeout,
            receiveTimeout: config.receiveTimeout,
            sendTimeout: config.sendTimeout,
            headers: const {
              'Accept': 'application/json',
            },
          ),
        ),
        globalErrorBus: globalErrorBus,
        trafficRecorder: config.debugToolsEnabled
            ? const DebugLogTrafficRecorder()
            : null,
        includeRawSecretsInCurl: config.debugToolsEnabled,
      );

  @lazySingleton
  RealtimeClient realtimeClient(AppConfig config) => SocketRealtimeClient(
        connectTimeout: config.connectTimeout,
      );

  @lazySingleton
  AppDataResetCoordinator dataResetCoordinator(
    SecurePreferenceStore securePreferenceStore,
    LiveTickerRepository liveTickerRepository,
    RealtimeClient realtimeClient,
  ) =>
      AppDataResetCoordinator([
        securePreferenceStore,
        liveTickerRepository,
        realtimeClient,
      ]);
}
