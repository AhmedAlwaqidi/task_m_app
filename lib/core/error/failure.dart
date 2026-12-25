/// The taxonomy of application failures.
///
/// Every failure carries a stable [code] (the backend's error code when one
/// exists, or a client-side slug otherwise) and a human-readable [message] that
/// is safe to show to the user. Additional typed fields on the leaf types carry
/// structured information, e.g. validation field errors or rate-limit retry
/// windows.
sealed class Failure {
  const Failure({required this.code, required this.message});

  /// Backend error code (e.g. `UNAUTHENTICATED`) or a client-side slug.
  final String code;

  /// A user-displayable message. Never contains secrets or raw stack traces.
  final String message;
}

/// No network connectivity; the request could not be sent.
final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.code = 'network',
    super.message = 'No internet connection.',
  });
}

/// The request timed out while connecting or waiting for a response.
final class TimeoutFailure extends Failure {
  const TimeoutFailure({
    super.code = 'timeout',
    super.message = 'The request timed out. Please try again.',
  });
}

/// The server responded with an error (5xx or an unexpected status/body).
final class ServerFailure extends Failure {
  const ServerFailure({
    super.code = 'server_error',
    super.message = 'Something went wrong on our side.',
    this.statusCode,
  });

  /// The HTTP status code, when one was received.
  final int? statusCode;
}

/// The server rejected the payload with per-field validation errors.
final class ValidationFailure extends Failure {
  const ValidationFailure({
    super.code = 'validation_error',
    super.message = 'Please correct the highlighted fields.',
    required this.fieldErrors,
  });

  /// Field-name to list of error messages rendered inline by forms.
  final Map<String, List<String>> fieldErrors;

  /// The first error message for [field], or null when the field is valid.
  String? firstError(String field) {
    final messages = fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }
}

/// The session is missing, expired, or the token was rejected.
final class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure({
    super.code = 'unauthenticated',
    super.message = 'Your session has expired. Please sign in again.',
  });
}

/// The requested resource does not exist.
final class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.code = 'not_found',
    super.message = 'The requested resource was not found.',
  });
}

/// A profile update was requested without any fields to change.
final class UserUpdateNoFieldFailure extends Failure {
  const UserUpdateNoFieldFailure()
    : super(code: 'no_field', message: 'Provide at least one field to update.');
}

/// Too many requests; the server asked us to back off.
final class RateLimitFailure extends Failure {
  const RateLimitFailure({
    super.code = 'rate_limited',
    super.message = 'Too many requests. Please wait a moment.',
    this.retryAfterSeconds,
  });

  /// Seconds to wait before retrying, when the server provided one.
  final int? retryAfterSeconds;
}
