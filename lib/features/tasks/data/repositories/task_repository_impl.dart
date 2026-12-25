import 'package:task_m_app/core/error/error.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/task_status.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_remote_data_source.dart';

/// Concrete [TaskRepository] backed by the remote data source.
final class TaskRepositoryImpl implements TaskRepository {
  const TaskRepositoryImpl(this._dataSource);

  final TaskRemoteDataSource _dataSource;

  @override
  Future<Result<List<Task>, Failure>> list({
    int page = 1,
    Map<String, dynamic> query = const {},
  }) async {
    final result = await _dataSource.list(page: page, query: query);
    return result.fold(
      onOk: (page_) => Ok<List<Task>, Failure>(page_.items),
      onErr: (failure) => Err<List<Task>, Failure>(failure),
    );
  }

  @override
  Future<Result<Task, Failure>> get(int id) => _dataSource.get(id);

  @override
  Future<Result<Task, Failure>> create({
    required String title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) {
    return _dataSource.create(
      title: title,
      description: description,
      status: status,
      priority: priority,
      dueAt: dueAt,
      projectId: projectId,
    );
  }

  @override
  Future<Result<Task, Failure>> update(
    int id, {
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) {
    return _dataSource.update(
      id,
      title: title,
      description: description,
      status: status,
      priority: priority,
      dueAt: dueAt,
      projectId: projectId,
    );
  }

  @override
  Future<Result<void, Failure>> delete(int id) => _dataSource.delete(id);
}
