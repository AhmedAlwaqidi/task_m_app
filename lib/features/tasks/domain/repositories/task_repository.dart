import 'package:task_m_app/core/error/error.dart';

import '../entities/task.dart';
import '../entities/task_priority.dart';
import '../entities/task_status.dart';

/// Filters applied to the task list request.
class TaskFilters {
  const TaskFilters({this.status, this.priority, this.projectId, this.search});

  final TaskStatus? status;
  final TaskPriority? priority;

  /// Filter by project id; 0 means tasks with no project.
  final int? projectId;
  final String? search;

  Map<String, dynamic> toQuery() => {
    if (status != null) 'status': status!.value,
    if (priority != null) 'priority': priority!.value,
    if (projectId != null) 'project_id': projectId,
    if (search != null && search!.isNotEmpty) 'search': search,
  };

  TaskFilters copyWith({
    TaskStatus? status,
    TaskPriority? priority,
    int? projectId,
    String? search,
    bool clearProjectId = false,
    bool clearSearch = false,
  }) {
    return TaskFilters(
      status: status ?? this.status,
      priority: priority ?? this.priority,
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      search: clearSearch ? null : (search ?? this.search),
    );
  }

  @override
  String toString() {
    final parts = <String>[
      if (status != null) 'status=${status!.value}',
      if (priority != null) 'priority=${priority!.value}',
      if (projectId != null) 'project_id=$projectId',
      if (search != null && search!.isNotEmpty) 'search=$search',
    ];
    return parts.isEmpty ? 'all' : parts.join(', ');
  }
}

/// The contract for task operations.
abstract interface class TaskRepository {
  /// Fetches one page of tasks.
  Future<Result<List<Task>, Failure>> list({
    int page,
    Map<String, dynamic> query,
  });

  /// Fetches a single task by id.
  Future<Result<Task, Failure>> get(int id);

  /// Creates a task and returns it.
  Future<Result<Task, Failure>> create({
    required String title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  });

  /// Updates a task with the given (partial) fields.
  Future<Result<Task, Failure>> update(
    int id, {
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  });

  /// Deletes a task.
  Future<Result<void, Failure>> delete(int id);
}
