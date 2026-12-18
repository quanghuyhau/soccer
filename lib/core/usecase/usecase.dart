import '../common/app_result.dart';

/// Base contract for domain use cases that require input [Params].
abstract interface class UseCase<T, Params> {
  Future<AppResult<T>> execute(Params params);
}

/// Base contract for domain use cases that take no input parameters.
abstract interface class NoParamsUseCase<T> {
  Future<AppResult<T>> execute();
}
