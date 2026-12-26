/// Runtime configuration for the application.
///
/// All environment-dependent values are injected via `--dart-define` at build
/// time, with sensible local-development defaults so the app runs out of the
/// box against the TaskFlow API on the host machine.
abstract final class Env {
  /// Base URL of the TaskFlow API.
  ///
  /// Override at build time with:
  /// `flutter run --dart-define=BASE_URL=http://localhost:8000/api/v1`
  /// `flutter run --dart-define=BASE_URL=http://10.0.2.2:8000/api/v1`
  /// (Android emulator reaches the host through `10.0.2.2`).
  static const String apiBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://task-m-production-4382d1ac.up.railway.app/api/v1',
  );

  /// Timeout applied when establishing a connection to the API.
  static const Duration connectTimeout = Duration(seconds: 15);

  /// Timeout applied when waiting for the API to produce a response body.
  static const Duration receiveTimeout = Duration(seconds: 15);

  /// Timeout applied when streaming a request body to the API.
  static const Duration sendTimeout = Duration(seconds: 15);
}
