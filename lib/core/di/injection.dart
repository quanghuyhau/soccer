import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../app/config/env_config.dart';
import 'injection.config.dart';

final sl = GetIt.instance;

/// Initializes auto-generated dependency registrations.
@InjectableInit()
Future<void> configureDependencies() async => sl.init();

/// Registers third-party dependencies for [injectable_generator].
@module
abstract class RegisterModule {
  @lazySingleton
  Dio get dio => Dio(
        BaseOptions(
          baseUrl: EnvConfig.baseUrl,
          connectTimeout: EnvConfig.connectTimeout,
          receiveTimeout: EnvConfig.receiveTimeout,
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
}
