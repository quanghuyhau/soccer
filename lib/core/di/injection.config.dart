// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:soccer/app/config/app_config.dart' as _i198;
import 'package:soccer/core/common/global_error_bus.dart' as _i232;
import 'package:soccer/core/di/injection.dart' as _i400;
import 'package:soccer/core/domain/data_resetter.dart' as _i334;
import 'package:soccer/core/network/api_client.dart' as _i75;
import 'package:soccer/core/realtime/realtime_client.dart' as _i20;
import 'package:soccer/core/security/flutter_secure_preference_store.dart'
    as _i534;
import 'package:soccer/core/security/secure_preference_store.dart' as _i269;
import 'package:soccer/features/live_gold_sliver/data/datasources/gold_silver_remote_datasource.dart'
    as _i680;
import 'package:soccer/features/live_gold_sliver/data/datasources/gold_silver_remote_datasource_impl.dart'
    as _i412;
import 'package:soccer/features/live_gold_sliver/data/repositories/gold_silver_repository_impl.dart'
    as _i261;
import 'package:soccer/features/live_gold_sliver/domain/repositories/gold_silver_repository.dart'
    as _i140;
import 'package:soccer/features/live_gold_sliver/presentation/cubit/gold_silver_cubit.dart'
    as _i148;
import 'package:soccer/features/live_ticker/data/datasources/binance_ticker_remote_datasource.dart'
    as _i437;
import 'package:soccer/features/live_ticker/data/datasources/binance_ticker_remote_datasource_impl.dart'
    as _i384;
import 'package:soccer/features/live_ticker/data/repositories/live_ticker_repository_impl.dart'
    as _i839;
import 'package:soccer/features/live_ticker/domain/repositories/live_ticker_repository.dart'
    as _i880;
import 'package:soccer/features/live_ticker/presentation/cubit/live_ticker_cubit.dart'
    as _i159;
import 'package:soccer/features/match_schedule/data/datasources/match_remote_datasource.dart'
    as _i634;
import 'package:soccer/features/match_schedule/data/datasources/match_remote_datasource_impl.dart'
    as _i357;
import 'package:soccer/features/match_schedule/data/repositories/match_repository_impl.dart'
    as _i38;
import 'package:soccer/features/match_schedule/domain/repositories/match_repository.dart'
    as _i629;
import 'package:soccer/features/match_schedule/domain/usecases/get_matches_usecase.dart'
    as _i528;
import 'package:soccer/features/match_schedule/presentation/cubit/match_list_cubit.dart'
    as _i412;
import 'package:soccer/features/player_stats/data/datasources/player_stats_remote_datasource.dart'
    as _i732;
import 'package:soccer/features/player_stats/data/datasources/player_stats_remote_datasource_impl.dart'
    as _i908;
import 'package:soccer/features/player_stats/data/repositories/player_stats_repository_impl.dart'
    as _i559;
import 'package:soccer/features/player_stats/domain/repositories/player_stats_repository.dart'
    as _i69;
import 'package:soccer/features/player_stats/domain/usecases/get_man_utd_player_stats_usecase.dart'
    as _i876;
import 'package:soccer/features/player_stats/presentation/cubit/player_stats_cubit.dart'
    as _i283;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i232.GlobalErrorBus>(() => _i232.GlobalErrorBus());
    gh.lazySingleton<_i198.AppConfig>(() => registerModule.appConfig);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(gh<_i198.AppConfig>()),
    );
    gh.lazySingleton<_i20.RealtimeClient>(
      () => registerModule.realtimeClient(gh<_i198.AppConfig>()),
    );
    gh.lazySingleton<_i269.SecurePreferenceStore>(
      () =>
          _i534.FlutterSecurePreferenceStore(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i680.GoldSilverRemoteDataSource>(
      () => _i412.GoldSilverRemoteDataSourceImpl(gh<_i20.RealtimeClient>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i75.ApiClient>(
      () => registerModule.apiClient(
        gh<_i361.Dio>(),
        gh<_i198.AppConfig>(),
        gh<_i232.GlobalErrorBus>(),
      ),
    );
    gh.lazySingleton<_i75.ApiClient>(
      () => registerModule.fplApiClient(
        gh<_i198.AppConfig>(),
        gh<_i232.GlobalErrorBus>(),
      ),
      instanceName: 'fplApiClient',
    );
    gh.lazySingleton<_i140.GoldSilverRepository>(
      () => _i261.GoldSilverRepositoryImpl(
        gh<_i680.GoldSilverRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i634.MatchRemoteDataSource>(
      () => _i357.MatchRemoteDataSourceImpl(
        gh<_i75.ApiClient>(),
        gh<_i198.AppConfig>(),
      ),
    );
    gh.lazySingleton<_i437.BinanceTickerRemoteDataSource>(
      () => _i384.BinanceTickerRemoteDataSourceImpl(gh<_i20.RealtimeClient>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i629.MatchRepository>(
      () => _i38.MatchRepositoryImpl(gh<_i634.MatchRemoteDataSource>()),
    );
    gh.factory<_i148.GoldSilverCubit>(
      () => _i148.GoldSilverCubit(gh<_i140.GoldSilverRepository>()),
    );
    gh.lazySingleton<_i732.PlayerStatsRemoteDataSource>(
      () => _i908.PlayerStatsRemoteDataSourceImpl(
        gh<_i75.ApiClient>(instanceName: 'fplApiClient'),
      ),
    );
    gh.lazySingleton<_i880.LiveTickerRepository>(
      () => _i839.LiveTickerRepositoryImpl(
        gh<_i437.BinanceTickerRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i528.GetMatchesUseCase>(
      () => _i528.GetMatchesUseCase(gh<_i629.MatchRepository>()),
    );
    gh.lazySingleton<_i69.PlayerStatsRepository>(
      () => _i559.PlayerStatsRepositoryImpl(
        gh<_i732.PlayerStatsRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i334.AppDataResetCoordinator>(
      () => registerModule.dataResetCoordinator(
        gh<_i269.SecurePreferenceStore>(),
        gh<_i880.LiveTickerRepository>(),
        gh<_i20.RealtimeClient>(),
      ),
    );
    gh.lazySingleton<_i876.GetManUtdPlayerStatsUseCase>(
      () => _i876.GetManUtdPlayerStatsUseCase(gh<_i69.PlayerStatsRepository>()),
    );
    gh.factory<_i412.MatchListCubit>(
      () => _i412.MatchListCubit(gh<_i528.GetMatchesUseCase>()),
    );
    gh.factory<_i159.LiveTickerCubit>(
      () => _i159.LiveTickerCubit(gh<_i880.LiveTickerRepository>()),
    );
    gh.factory<_i283.PlayerStatsCubit>(
      () => _i283.PlayerStatsCubit(gh<_i876.GetManUtdPlayerStatsUseCase>()),
    );
    return this;
  }
}

class _$RegisterModule extends _i400.RegisterModule {}
