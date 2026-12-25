import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/storage/token_store.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

/// Concrete [AuthRepository] that persists the token on login/register.
final class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource dataSource,
    required TokenStore tokenStore,
  }) : _dataSource = dataSource,
       _tokenStore = tokenStore;

  final AuthRemoteDataSource _dataSource;
  final TokenStore _tokenStore;

  @override
  Future<Result<User, Failure>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await _dataSource.register(
      name: name,
      email: email,
      password: password,
    );
    return result.fold(
      onOk: (auth) async {
        await _tokenStore.setToken(auth.token);
        return Ok<User, Failure>(auth.user);
      },
      onErr: (failure) => Err<User, Failure>(failure),
    );
  }

  @override
  Future<Result<User, Failure>> login({
    required String email,
    required String password,
  }) async {
    final result = await _dataSource.login(email: email, password: password);
    return result.fold(
      onOk: (auth) async {
        await _tokenStore.setToken(auth.token);
        return Ok<User, Failure>(auth.user);
      },
      onErr: (failure) => Err<User, Failure>(failure),
    );
  }

  @override
  Future<Result<User, Failure>> me() async {
    final result = await _dataSource.me();
    return result.fold(
      onOk: (dto) => Ok<User, Failure>(dto.user),
      onErr: (failure) => Err<User, Failure>(failure),
    );
  }

  @override
  Future<Result<void, Failure>> logout() async {
    final result = await _dataSource.logout();
    await _tokenStore.clear();
    return result.fold(
      onOk: (_) => Ok<void, Failure>(null),
      onErr: (failure) => Err<void, Failure>(failure),
    );
  }

  @override
  Future<Result<User, Failure>> updateProfile({
    String? name,
    String? email,
  }) async {
    if (name == null && email == null) {
      return const Err(UserUpdateNoFieldFailure());
    }
    final result = await _dataSource.updateProfile(
      name: name ?? '',
      email: email ?? '',
    );
    return result.fold(
      onOk: (dto) => Ok<User, Failure>(dto.user),
      onErr: (failure) => Err<User, Failure>(failure),
    );
  }
}
