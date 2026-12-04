import 'failure.dart';

/// Typed outcome returned by repositories instead of throwing exceptions to UI.
sealed class Result<T, F extends Failure> {
  const Result();

  /// Returns `true` when this result holds a [Success] value.
  bool get isSuccess => this is Success<T, F>;

  /// Returns `true` when this result holds an [Err] failure.
  bool get isFailure => this is Err<T, F>;

  /// Exhaustively transforms either the success value or failure.
  R when<R>({
    required R Function(T value) success,
    required R Function(F failure) failure,
  }) {
    return switch (this) {
      Success<T, F>(:final value) => success(value),
      Err<T, F>(failure: final err) => failure(err),
    };
  }
}

/// Successful outcome wrapping [value].
final class Success<T, F extends Failure> extends Result<T, F> {
  /// Creates a [Success] outcome.
  const Success(this.value);

  /// The produced value.
  final T value;
}

/// Failed outcome wrapping [failure].
final class Err<T, F extends Failure> extends Result<T, F> {
  /// Creates an [Err] outcome.
  const Err(this.failure);

  /// The typed failure.
  final F failure;
}
