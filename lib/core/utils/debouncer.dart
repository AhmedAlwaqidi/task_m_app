import 'dart:async';

/// Debounces a rapid stream of calls.
final class Debouncer {
  Debouncer({Duration duration = const Duration(milliseconds: 300)})
    : _duration = duration;

  final Duration _duration;
  Timer? _timer;

  /// Schedules [action] to run after [duration] without further calls.
  void run(String key, void Function() action) {
    _timer?.cancel();
    _timer = Timer(_duration, action);
  }

  /// Cancels any pending action.
  void cancel() {
    _timer?.cancel();
  }
}
