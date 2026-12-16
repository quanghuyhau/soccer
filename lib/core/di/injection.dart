import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../app/config/app_config.dart';
import '../domain/data_resetter.dart';
import '../network/api_client.dart';
import '../network/recorder/http_traffic_recorder.dart';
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
  ApiClient apiClient(Dio dio, AppConfig config) => ApiClient(
        dio,
        trafficRecorder: config.debugToolsEnabled
            ? const DebugLogTrafficRecorder()
            : null,
      );

  @lazySingleton
  AppDataResetCoordinator dataResetCoordinator(
    SecurePreferenceStore securePreferenceStore,
  ) =>
      AppDataResetCoordinator([
        securePreferenceStore,
      ]);
}
