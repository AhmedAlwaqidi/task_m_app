import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A time source that can be injected for testability.
abstract final class Clock {
  const Clock();

  /// Returns the current time.
  DateTime now();

  /// Converts [date] to UTC.
  DateTime toUtc(DateTime date);

  /// Converts [date] to local.
  DateTime toLocal(DateTime date);
}

/// [Clock] backed by the system clock.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();

  @override
  DateTime toUtc(DateTime date) => date.toUtc();

  @override
  DateTime toLocal(DateTime date) => date.toLocal();
}

/// Provides the active [Clock]; overridden with [SystemClock] in bootstrap.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
