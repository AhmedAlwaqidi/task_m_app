---
name: typed-results-and-failures
description: The error spine for this app — sealed Result<Ok|Err, Failure>, the Failure taxonomy (Network, Timeout, Server, Validation with fieldErrors, Unauthenticated, NotFound, RateLimit), the single HTTP-code-to-Failure mapping table, the rule that only data/ code converts exceptions, and how the UI renders each failure exhaustively. Use when writing any I/O boundary, mapping an API or storage error, or handling an error in a screen.
---

# Typed Results and Failures

Pure functions are **total**: they return uncertainty, they never throw. Recoverable I/O returns a sealed `Result<T, F extends Failure>` that callers switch exhaustively. Exceptions exist only inside the boundary that touches the platform, and are converted there.

## The types

```dart
sealed class Result<T, F extends Failure> {
  const Result();
}

final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);
  final T value;
}

final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);
  final F failure;
}

sealed class Failure {
  const Failure({required this.code, required this.message});
  final String code;       // stable, machine-readable, e.g. "VALIDATION_ERROR"
  final String message;    // server message when present, else "" (UI localizes)
}
```

Extension helpers on `Result`: `fold(onOk, onErr)`, `getOrElse(or)`, `map`. `switch (result) { case Ok(): …; case Err(): …; }` is exhaustive — no `default`, no `case _`.

## Failure taxonomy (single source)

| Failure | Carries | When |
|---|---|---|
| `NetworkFailure` | cause | No response: connection error, DNS, socket |
| `TimeoutFailure` | cause | Connect/receive timeout elapsed |
| `ServerFailure` | statusCode, cause | 5xx, 405, unknown envelope shape, 500 `SERVER_ERROR` |
| `ValidationFailure` | `Map<String, List<String>> fieldErrors` | 422 with `code: VALIDATION_ERROR` |
| `UnauthenticatedFailure` | — | 401 `UNAUTHENTICATED` on an authenticated path |
| `NotFoundFailure` | — | 404 `NOT_FOUND` |
| `RateLimitFailure` | retryAfter | 429 `TOO_MANY_REQUESTS` |

Domain-specific failures (e.g. `AuthFailure`) extend this sealed class and add nothing but a named constructor; they never add fields the UI cannot render.

## Mapping table — one place

`core/network/error_interceptor.dart` + `FailureMapper` are the **only** code that converts an exception into a `Failure`:

| Condition | Failure |
|---|---|
| `DioExceptionType.connectionError`, `connectionTimeout` w/o response | `NetworkFailure` |
| `DioExceptionType.connectionTimeout`, `receiveTimeout`, `sendTimeout` | `TimeoutFailure` |
| 401 + `UNAUTHENTICATED` (non-auth path) | `UnauthenticatedFailure` |
| 404 + `NOT_FOUND` | `NotFoundFailure` |
| 422 + `VALIDATION_ERROR` | `ValidationFailure(fieldErrors)` |
| 429 + `TOO_MANY_REQUESTS` | `RateLimitFailure(retryAfter: header)` |
| 405 / 500 / unparseable envelope | `ServerFailure` |
| Any other exception in a repository | `ServerFailure` (logged through the error channel) |

Login/register 422 is a `ValidationFailure` too — it is not an authentication failure.

## UI rendering rules

1. Only `ValidationFailure.fieldErrors` renders per form field; everything else renders `failure.message` when non-empty, else a localized fallback keyed by `failure.code`.
2. `UnauthenticatedFailure` is handled **globally**: the auth interceptor clears the token, `AuthNotifier` goes to `AuthUnauthenticated`, the router redirects. Screens do not show their own 401 dialog.
3. `RateLimitFailure` shows the server message and disables the submit control for `retryAfter`.
4. `NetworkFailure` / `TimeoutFailure` render the shared `ErrorView` with a Retry action that re-invokes the ViewModel method.
5. A failure that cannot be rendered is a bug: it fails through `FlutterError.onError`, it is never swallowed.

## Rules

- Repositories, data sources, and Notifiers return/handle `Result`; they never `throw` across a layer boundary and never `catch` outside the converting boundary.
- No `Failure` reaches a widget as an exception; no `Exception` type crosses into `domain/`.
- Failure `code` strings match the backend's `code` field verbatim (`VALIDATION_ERROR`, `UNAUTHENTICATED`, …).
- `ValidationFailure.fieldErrors` keys are backend field names (`email`, `password`); the form maps them to its own fields in one place.

## Anti-patterns

- `try { … } catch (e) { return Err(...) }` scattered in ViewModels instead of one mapper.
- `Failure` carrying a localized English string produced in `data/`.
- `catch (_) {}`, `on Exception catch (_)`, or rethrowing a `DioException` past the data layer.
- `switch (failure) { default: … }` — every failure case is named.
- Storing the failure in state **and** showing a snackbar from two places.

## Related skills

`flutter-clean-architecture` (where mappers live), `api-client-dio` (the interceptor that feeds the mapper), `riverpod-clean-architecture` (how Notifiers consume `Result`), `testing-strategy` (error-path tests).
