import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/network/api_client.dart';
import 'package:task_m_app/shared/pagination.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/task_status.dart';

/// Remote data source for the /tasks endpoints.
final class TaskRemoteDataSource {
  const TaskRemoteDataSource(this._client);

  final ApiClient _client;

  Future<Result<PaginatedResult<Task>, Failure>> list({
    required int page,
    Map<String, dynamic> query = const {},
  }) {
    return _client.getList<Task>(
      '/tasks',
      queryParameters: {...query, 'page': page},
      parser: Task.fromJson,
    );
  }

  Future<Result<Task, Failure>> get(int id) {
    return _client.get<Task>('/tasks/$id', parser: Task.fromJson);
  }

  Future<Result<Task, Failure>> create({
    required String title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) {
    return _client.post<Task>(
      '/tasks',
      data: {
        'title': title,
        if (description != null) 'description': description,
        if (status != null) 'status': status.value,
        if (priority != null) 'priority': priority.value,
        if (dueAt != null) 'due_at': dueAt.toUtc().toIso8601String(),
        if (projectId != null) 'project_id': projectId,
      },
      parser: Task.fromJson,
    );
  }

  Future<Result<Task, Failure>> update(
    int id, {
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) {
    return _client.patch<Task>(
      '/tasks/$id',
      data: {
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (status != null) 'status': status.value,
        if (priority != null) 'priority': priority.value,
        if (dueAt != null) 'due_at': dueAt.toUtc().toIso8601String(),
        if (projectId != null) 'project_id': projectId,
      },
      parser: Task.fromJson,
    );
  }

  Future<Result<void, Failure>> delete(int id) {
    return _client.delete('/tasks/$id');
  }
}
