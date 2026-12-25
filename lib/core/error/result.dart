import 'failure.dart';

/// The result of an operation that can fail.
///
/// A [Result] is always exactly one of [Ok], carrying the success [T], or
/// [Err], carrying a typed [F] failure. It is never both and never neither.
/// Domain repositories return `Result<T, Failure>` and presentation code
/// switches exhaustively over the two cases.
sealed class Result<T, F extends Failure> {
  const Result();
}

/// The successful outcome, wrapping a [value] of type [T].
final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);

  final T value;
}

/// The failed outcome, wrapping the typed [failure].
final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);

  final F failure;
}

/// Extension helpers for working with [Result] values ergonomically.
extension ResultX<T, F extends Failure> on Result<T, F> {
  /// Transforms the wrapped [T] with [transform] if this is an [Ok].
  ///
  /// The failure type of the returned [Result] is widened to [F2] so a single
  /// mapping expression can produce failures of any domain failure subtype.
  Result<R, F2> map<R, F2 extends Failure>(R Function(T value) transform) {
    return switch (this) {
      Ok(value: final value) => Ok<R, F2>(transform(value)),
      Err(failure: final failure) => Err<R, F2>(failure as F2),
    };
  }

  /// Collapses a [Result] into a plain value using [onOk] and [onErr].
  R fold<R>({
    required R Function(T value) onOk,
    required R Function(F failure) onErr,
  }) {
    return switch (this) {
      Ok(value: final value) => onOk(value),
      Err(failure: final failure) => onErr(failure),
    };
  }

  /// Returns the wrapped [T] if this is an [Ok]; otherwise returns [fallback].
  ///
  /// Prefer [fold] or exhaustive switching when the failure matters. This is
  /// strictly for call sites where a default value is the correct behavior.
  T getOrElse(T fallback) {
    return switch (this) {
      Ok(value: final value) => value,
      Err() => fallback,
    };
  }

  /// Whether this result is an [Ok].
  bool get isOk => switch (this) {
    Ok() => true,
    Err() => false,
  };

  /// Whether this result is an [Err].
  bool get isErr => !isOk;
}
