// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:soccer/core/di/injection.dart' as _i400;
import 'package:soccer/core/network/dio_client.dart' as _i193;
import 'package:soccer/features/match_schedule/data/datasources/match_remote_datasource.dart'
    as _i634;
import 'package:soccer/features/match_schedule/data/repositories/match_repository_impl.dart'
    as _i38;
import 'package:soccer/features/match_schedule/domain/repositories/match_repository.dart'
    as _i629;
import 'package:soccer/features/match_schedule/domain/usecases/get_matches_usecase.dart'
    as _i528;
import 'package:soccer/features/match_schedule/presentation/cubit/match_list_cubit.dart'
    as _i412;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i193.DioClient>(() => _i193.DioClient(gh<_i361.Dio>()));
    gh.lazySingleton<_i634.MatchRemoteDataSource>(
      () => _i634.MatchRemoteDataSourceImpl(gh<_i193.DioClient>()),
    );
    gh.lazySingleton<_i629.MatchRepository>(
      () => _i38.MatchRepositoryImpl(gh<_i634.MatchRemoteDataSource>()),
    );
    gh.lazySingleton<_i528.GetMatchesUseCase>(
      () => _i528.GetMatchesUseCase(gh<_i629.MatchRepository>()),
    );
    gh.factory<_i412.MatchListCubit>(
      () => _i412.MatchListCubit(gh<_i528.GetMatchesUseCase>()),
    );
    return this;
  }
}

class _$RegisterModule extends _i400.RegisterModule {}
