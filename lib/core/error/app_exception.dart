/// A structured exception produced by the networking layer.
///
/// The [ErrorInterceptor] converts any `DioException` into an [ApiException]
/// so the rest of the application never touches dio types directly. The
/// [FailureMapper] then converts an [ApiException] into the sealed [Failure]
/// taxonomy.
final class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.endpoint,
    this.fieldErrors = const {},
  });

  /// The HTTP status code, when the server responded. Null for transport
  /// failures such as timeouts or a missing connection.
  final int? statusCode;

  /// Which request this exception applies to.
  final String? endpoint;

  /// The backend error code (e.g. `UNAUTHENTICATED`).
  final String code;

  /// A user-displayable message.
  final String message;

  /// Field-name to error-message list for `422` validation responses.
  final Map<String, List<String>> fieldErrors;

  /// The first error message for [field], or null when the field is valid.
  String? firstError(String field) {
    final messages = fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, '
      'code: $code, message: $message)';
}
