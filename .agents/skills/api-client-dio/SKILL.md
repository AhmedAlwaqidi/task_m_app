---
name: api-client-dio
description: The networking layer for the TaskFlow Laravel API — base URL config with --dart-define and per-platform overrides (localhost, 10.0.2.2 emulator, ATS/cleartext), one Dio built in a provider, AuthInterceptor with secure token storage and 401 session clearing, ErrorInterceptor, ApiEnvelope and PaginatedResult parsing, typed ApiClient helpers returning Result, Retry-After handling, and http_mock_adapter test patterns. Use when writing or reviewing anything in core/network.
---

# API Client (Dio) for the TaskFlow API

Backend: Laravel, `/api/v1`, Sanctum bearer tokens, JSON envelope `{ success, message, data, meta?, code?, errors? }`. Default base URL `http://localhost:8000/api/v1`.

## Config

```dart
abstract final class Env {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
```

| Target | How |
|---|---|
| Desktop / web / iOS simulator | Default URL. iOS debug only: `NSAllowsLocalNetworking` in Info.plist. |
| Android emulator | `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1` + debug-only `network_security_config.xml` permitting cleartext for `10.0.2.2`. |
| Physical device | Host LAN IP via `--dart-define`; same debug cleartext rule. |
| Release | Never `localhost`; a real host via `--dart-define`. Cleartext rules stay debug-scoped. |

## One Dio, one place

```dart
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: Env.apiBaseUrl,
    connectTimeout: Env.connectTimeout,
    receiveTimeout: Env.receiveTimeout,
    headers: const {'Accept': 'application/json'},
  ));
  dio.interceptors.addAll([
    AuthInterceptor(ref.watch(tokenStoreProvider), ref),
    ErrorInterceptor(),
  ]);
  return dio;
});
```

- `AuthInterceptor`: reads the token from `TokenStore` (secure storage with in-memory cache), sets `Authorization: Bearer <token>` except on `/auth/login`, `/auth/register`. On a 401 from any other path: clear token, notify `AuthNotifier` (via a callback injected in the interceptor, not a global), continue the error path. It never fires on login/register — those return 422 on bad credentials.
- `ErrorInterceptor`: converts every `DioException` to `ApiException(statusCode, code, message, fieldErrors)` and lets the repository mapper produce a `Failure` (`typed-results-and-failures`). It never logs the token or request bodies.

## Typed client

```dart
class ApiClient {
  Future<Result<T, Failure>> get<T>(String path, {Map<String, dynamic>? query, required T Function(dynamic data) parser}) async { … }
  Future<Result<T, Failure>> post<T>(String path, {Object? body, …}) async { … }
  Future<Result<T, Failure>> patch<T>(String path, {Object? body, …}) async { … }
  Future<Result<void, Failure>> delete(String path) async { … }
}
```

Every method returns `Result`; `DioException` stops at the client.

## Envelope and pagination

```dart
final envelope = ApiEnvelope.parse(json, (data) => TaskDto.fromJson(data as Map<String, dynamic>).toDomain());
final page = ApiEnvelope.parseList<Task>(json, metaParser: PaginationMeta.fromJson, parser: …);
```

- `PaginationMeta`: `currentPage`, `perPage`, `total`, `lastPage`, `hasMore` — all `(json['…'] as num).toInt()`.
- Timestamps: `DateTime.parse(s).toLocal()` in the mapper; request dates go out as UTC ISO-8601.
- IDs: `(json['id'] as num).toInt()`. Unknown JSON keys are ignored; missing non-nullable fields are a bug and throw inside the DTO (converted to `ServerFailure`), never silently defaulted.
- `429` exposes `Retry-After` into `RateLimitFailure.retryAfter`.

## Test pattern

Use `http_mock_adapter` against the real `Dio` so interceptors run:

```dart
final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
  ..interceptors.add(ErrorInterceptor());
final adapter = DioAdapter(dio: dio);
dio.httpClientAdapter = adapter;
adapter.onGet('/tasks', data: {'success': true, 'data': [...], 'meta': {...}});
```

Assert the outgoing path, query parameters, and `Authorization` header; assert the parsed `Result`, not the raw JSON.

## Anti-patterns

- `Dio()` constructed in a widget, Notifier, or data source method.
- Token read from `SharedPreferences`, printed, or written to any log.
- `dio.dioOptions` mutation after build; interceptors added per request.
- Parsing `data` inside a screen; a screen importing `dio`.
- Swallowing a 429 by retrying immediately without `Retry-After`.

## Related skills

`typed-results-and-failures` (mapping), `riverpod-clean-architecture` (providers), `flutter-clean-architecture` (data sources call `ApiClient`), `testing-strategy` (mock adapter tests).
