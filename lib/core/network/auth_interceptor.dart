import 'package:dio/dio.dart';

import '../storage/token_store.dart';

/// Injects the Bearer token into outgoing requests and clears the session
/// on 401 responses from non-auth endpoints.
final class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStore, this._onUnauthenticated);

  final TokenStore _tokenStore;
  final void Function() _onUnauthenticated;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final path = options.path;
    final isAuthPath =
        path.startsWith('/auth/login') || path.startsWith('/auth/register');
    if (!isAuthPath) {
      final token = await _tokenStore.getToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    if (response.statusCode == 401) {
      final path = response.requestOptions.path;
      if (!path.startsWith('/auth/login') &&
          !path.startsWith('/auth/register')) {
        await _tokenStore.clear();
        _onUnauthenticated();
      }
    }
    handler.next(response);
  }
}
