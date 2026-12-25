import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/network/api_client.dart';

import '../models/auth_response_dto.dart';
import '../models/user_dto.dart';

/// Remote data source for auth endpoints.
final class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);

  final ApiClient _client;

  Future<Result<AuthResponseDto, Failure>> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _client.post<AuthResponseDto>(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
      },
      parser: AuthResponseDto.fromJson,
    );
  }

  Future<Result<AuthResponseDto, Failure>> login({
    required String email,
    required String password,
  }) {
    return _client.post<AuthResponseDto>(
      '/auth/login',
      data: {'email': email, 'password': password},
      parser: AuthResponseDto.fromJson,
    );
  }

  Future<Result<UserDto, Failure>> me() {
    return _client.get<UserDto>('/auth/me', parser: UserDto.fromJson);
  }

  Future<Result<void, Failure>> logout() {
    return _client.delete('/auth/logout');
  }

  Future<Result<UserDto, Failure>> updateProfile({
    required String name,
    required String email,
  }) {
    return _client.patch<UserDto>(
      '/auth/me',
      data: {'name': name, 'email': email},
      parser: UserDto.fromJson,
    );
  }
}
