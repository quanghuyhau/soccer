import 'app_error.dart';

/// Functional result type representing either a [Success] value or a [Failure] [AppError].
sealed class AppResult<T> {
  const AppResult();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? getOrNull() => switch (this) {
        Success<T>(:final value) => value,
        Failure<T>() => null,
      };

  T getOrElse(T Function(AppError error) fallback) => switch (this) {
        Success<T>(:final value) => value,
        Failure<T>(:final error) => fallback(error),
      };

  AppResult<R> map<R>(R Function(T value) transform) => switch (this) {
        Success<T>(:final value) => Success(transform(value)),
        Failure<T>(:final error) => Failure(error),
      };

  AppResult<R> flatMap<R>(AppResult<R> Function(T value) transform) =>
      switch (this) {
        Success<T>(:final value) => transform(value),
        Failure<T>(:final error) => Failure(error),
      };

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(AppError error) onFailure,
  }) =>
      switch (this) {
        Success<T>(:final value) => onSuccess(value),
        Failure<T>(:final error) => onFailure(error),
      };

  AppResult<T> onSuccess(void Function(T value) action) {
    if (this case Success<T>(:final value)) {
      action(value);
    }
    return this;
  }

  AppResult<T> onFailure(void Function(AppError error) action) {
    if (this case Failure<T>(:final error)) {
      action(error);
    }
    return this;
  }
}

final class Success<T> extends AppResult<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends AppResult<T> {
  const Failure(this.error);
  final AppError error;
}
