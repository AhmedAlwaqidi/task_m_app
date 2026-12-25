import 'package:dio/dio.dart';

import '../../shared/pagination.dart';
import '../error/error.dart';
import 'api_envelope.dart';

/// A thin typed wrapper over [Dio] that always returns [Result] and never
/// leaks [DioException] to callers.
final class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  static const _authSkipPaths = {'/auth/login', '/auth/register'};

  bool _isAuthPath(String path) => _authSkipPaths.contains(path);

  /// GET a single resource wrapped in the standard envelope.
  Future<Result<T, Failure>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
      );
      final body = response.data as Map<String, dynamic>;
      final result = ApiEnvelope.parse(body, parser);
      return Ok(result);
    } on DioException catch (e) {
      return Err(_mapDioException(e, path));
    }
  }

  /// GET a paginated list wrapped in the standard envelope.
  Future<Result<PaginatedResult<T>, Failure>> getList<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
      );
      final body = response.data as Map<String, dynamic>;
      final result = ApiEnvelope.parseList(body, parser);
      return Ok(result);
    } on DioException catch (e) {
      return Err(_mapDioException(e, path));
    }
  }

  /// POST and parse a single-resource envelope response.
  Future<Result<T, Failure>> post<T>(
    String path, {
    Map<String, dynamic>? data,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: data);
      final body = response.data as Map<String, dynamic>;
      final result = ApiEnvelope.parse(body, parser);
      return Ok(result);
    } on DioException catch (e) {
      return Err(_mapDioException(e, path));
    }
  }

  /// PATCH and parse a single-resource envelope response.
  Future<Result<T, Failure>> patch<T>(
    String path, {
    Map<String, dynamic>? data,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(path, data: data);
      final body = response.data as Map<String, dynamic>;
      final result = ApiEnvelope.parse(body, parser);
      return Ok(result);
    } on DioException catch (e) {
      return Err(_mapDioException(e, path));
    }
  }

  /// DELETE a resource; the response body is not parsed.
  Future<Result<void, Failure>> delete(String path) async {
    try {
      await _dio.delete<void>(path);
      return Ok<void, Failure>(null);
    } on DioException catch (e) {
      return Err(_mapDioException(e, path));
    }
  }

  Failure _mapDioException(DioException e, String path) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout => TimeoutFailure(),
      DioExceptionType.connectionError => NetworkFailure(),
      DioExceptionType.badResponse => _mapBadResponse(e, path),
      _ => ServerFailure(message: e.message ?? 'Unknown error'),
    };
  }

  Failure _mapBadResponse(DioException e, String path) {
    final statusCode = e.response?.statusCode;
    final (code, message, fieldErrors, _) = ApiEnvelope.parseErrorBody(
      e.response?.data,
      statusCode,
    );

    if (statusCode == 401 && !_isAuthPath(path)) {
      return UnauthenticatedFailure(message: message);
    }
    if (statusCode == 404) {
      return NotFoundFailure(message: message);
    }
    if (statusCode == 422) {
      return ValidationFailure(message: message, fieldErrors: fieldErrors);
    }
    if (statusCode == 429) {
      final retryAfter = e.response?.headers.value('Retry-After');
      final retrySeconds = retryAfter != null ? int.tryParse(retryAfter) : null;
      return RateLimitFailure(
        message: message,
        retryAfterSeconds: retrySeconds,
      );
    }
    return ServerFailure(message: message, statusCode: statusCode);
  }
}
