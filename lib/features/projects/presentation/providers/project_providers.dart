import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:task_m_app/features/auth/presentation/providers/auth_providers.dart';

import '../../data/datasources/project_remote_data_source.dart';
import '../../data/repositories/project_repository_impl.dart';
import '../../domain/repositories/project_repository.dart';

final projectRemoteDataSourceProvider = Provider<ProjectRemoteDataSource>(
  (ref) => ProjectRemoteDataSource(ref.watch(apiClientProvider)),
);

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepositoryImpl(ref.watch(projectRemoteDataSourceProvider));
});
