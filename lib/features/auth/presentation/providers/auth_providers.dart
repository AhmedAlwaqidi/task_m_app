import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:task_m_app/core/network/api_client.dart';
import 'package:task_m_app/core/network/network.dart';
import 'package:task_m_app/core/storage/storage.dart';

import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../notifiers/auth_notifier.dart';

final secureStorageProvider = Provider<SecureStorage>((ref) {
  return const FlutterSecureStorageImpl();
});

final tokenStoreProvider = Provider<TokenStore>((ref) {
  return TokenStore(ref.watch(secureStorageProvider));
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  dio.interceptors.add(
    AuthInterceptor(
      ref.watch(tokenStoreProvider),
      () => ref.read(authNotifierProvider.notifier).forceUnauthenticated(),
    ),
  );
  return ApiClient(dio);
});

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    dataSource: ref.watch(authRemoteDataSourceProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  );
});
