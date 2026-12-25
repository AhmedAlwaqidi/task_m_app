import 'package:task_m_app/core/error/error.dart';

import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/project_remote_data_source.dart';

/// Concrete [ProjectRepository] backed by the remote data source.
final class ProjectRepositoryImpl implements ProjectRepository {
  const ProjectRepositoryImpl(this._dataSource);

  final ProjectRemoteDataSource _dataSource;

  @override
  Future<Result<List<Project>, Failure>> list({
    int page = 1,
    Map<String, dynamic> query = const {},
  }) async {
    final result = await _dataSource.list(page: page, query: query);
    return result.fold(
      onOk: (page_) => Ok<List<Project>, Failure>(page_.items),
      onErr: (failure) => Err<List<Project>, Failure>(failure),
    );
  }

  @override
  Future<Result<Project, Failure>> get(int id) => _dataSource.get(id);

  @override
  Future<Result<Project, Failure>> create({
    required String name,
    String? color,
    bool? isArchived,
  }) {
    return _dataSource.create(name: name, color: color, isArchived: isArchived);
  }

  @override
  Future<Result<Project, Failure>> update(
    int id, {
    String? name,
    String? color,
    bool? isArchived,
  }) {
    return _dataSource.update(
      id,
      name: name,
      color: color,
      isArchived: isArchived,
    );
  }

  @override
  Future<Result<void, Failure>> delete(int id) => _dataSource.delete(id);
}
