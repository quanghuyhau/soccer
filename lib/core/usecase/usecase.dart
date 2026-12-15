import '../utils/result.dart';

/// Base contract for all domain use cases.
abstract interface class UseCase<T, Params> {
  Future<Result<T>> call(Params params);
}

/// Marker class for use cases that do not require input parameters.
final class NoParams {
  const NoParams();
}
