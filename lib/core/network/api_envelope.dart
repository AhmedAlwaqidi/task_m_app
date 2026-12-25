import '../../shared/pagination.dart';

/// Parses the standard TaskFlow API envelope.
final class ApiEnvelope {
  const ApiEnvelope._();

  /// Parses a single-item envelope: { "data": { ... } }.
  static T parse<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromData,
  ) {
    final data = json['data'] as Map<String, dynamic>;
    return fromData(data);
  }

  /// Parses a list envelope with optional pagination:
  /// { "data": [ ... ], "meta": { ... } }.
  static PaginatedResult<T> parseList<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final data = json['data'] as List<dynamic>? ?? const <dynamic>[];
    final items = data.map((e) => fromItem(e as Map<String, dynamic>)).toList();
    final rawMeta = json['meta'] as Map<String, dynamic>?;
    final PaginationMeta? meta = rawMeta == null
        ? null
        : PaginationMeta(
            currentPage: (rawMeta['current_page'] as num).toInt(),
            perPage: (rawMeta['per_page'] as num).toInt(),
            total: (rawMeta['total'] as num).toInt(),
            lastPage: (rawMeta['last_page'] as num).toInt(),
          );
    return PaginatedResult(items: items, meta: meta);
  }

  /// Extracts error details from a failed API response body.
  static (
    String code,
    String message,
    Map<String, List<String>> fieldErrors,
    int? statusCode,
  )
  parseErrorBody(dynamic body, int? statusCode) {
    if (body is Map<String, dynamic>) {
      final errors = <String, List<String>>{};
      final rawErrors = body['errors'];
      if (rawErrors is Map<String, dynamic>) {
        rawErrors.forEach((field, messages) {
          if (messages is List) {
            errors[field] = messages.map((e) => e.toString()).toList();
          }
        });
      }
      return (
        body['code']?.toString() ?? 'unknown',
        body['message']?.toString() ?? 'Unknown error',
        errors,
        statusCode,
      );
    }
    return ('unknown', 'Unknown error', <String, List<String>>{}, statusCode);
  }
}
