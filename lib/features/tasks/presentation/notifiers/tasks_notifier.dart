import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:task_m_app/core/error/error.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/task_status.dart';
import '../../domain/repositories/task_repository.dart';
import '../providers/task_providers.dart';

/// The state of the task list screen.
sealed class TasksState {
  const TasksState();
}

class TasksLoading extends TasksState {
  const TasksLoading();
}

class TasksLoaded extends TasksState {
  const TasksLoaded({
    required this.tasks,
    this.furtherLoading = false,
    this.hasMore = false,
  });

  final List<Task> tasks;

  /// True while a background refresh or pagination page is in flight.
  final bool furtherLoading;
  final bool hasMore;

  TasksLoaded copyWithTasks(List<Task> tasks) =>
      TasksLoaded(tasks: tasks, hasMore: hasMore);
}

class TasksError extends TasksState {
  const TasksError(this.failure);

  final Failure failure;
}

/// Notifier that owns the task list: fetching, filtering, CRUD.
final class TasksNotifier extends Notifier<TasksState> {
  TaskRepository get _repository => ref.read(taskRepositoryProvider);

  TaskFilters _filters = const TaskFilters();
  int _currentPage = 1;

  TaskFilters get filters => _filters;

  @override
  TasksState build() => const TasksLoading();

  /// Loads the first page with the current filters.
  Future<void> refresh() async {
    _currentPage = 1;
    final result = await _repository.list(page: 1, query: _filters.toQuery());
    result.fold(
      onOk: (tasks) {
        state = TasksLoaded(tasks: tasks, hasMore: tasks.isNotEmpty);
      },
      onErr: (failure) {
        state = TasksError(failure);
      },
    );
  }

  /// Loads the next page, appending to the current list.
  Future<void> loadMore() async {
    final current = state;
    if (current is! TasksLoaded || !current.hasMore || current.furtherLoading) {
      return;
    }
    final next = _currentPage + 1;
    state = TasksLoaded(
      tasks: current.tasks,
      furtherLoading: true,
      hasMore: current.hasMore,
    );
    final result = await _repository.list(
      page: next,
      query: _filters.toQuery(),
    );
    result.fold(
      onOk: (tasks) {
        _currentPage = next;
        final loaded = state;
        if (loaded is TasksLoaded) {
          state = TasksLoaded(
            tasks: [...loaded.tasks, ...tasks],
            hasMore: tasks.isNotEmpty,
          );
        }
      },
      onErr: (_) {
        final loaded = state;
        if (loaded is TasksLoaded) {
          state = TasksLoaded(tasks: loaded.tasks, hasMore: loaded.hasMore);
        }
      },
    );
  }

  /// Applies new filters and reloads from page 1.
  Future<void> applyFilters(TaskFilters newFilters) async {
    _filters = newFilters;
    state = const TasksLoading();
    await refresh();
  }

  /// Creates a task and refreshes the list so it appears in place.
  Future<Failure?> create({
    required String title,
    String? description,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) async {
    final result = await _repository.create(
      title: title,
      description: description,
      status: TaskStatus.todo,
      priority: priority,
      dueAt: dueAt,
      projectId: projectId,
    );
    return result.fold(
      onOk: (_) async {
        await refresh();
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  /// Toggles a task between done and todo.
  Future<void> toggleDone(Task task) async {
    final newStatus = task.isDone ? TaskStatus.todo : TaskStatus.done;
    final result = await _repository.update(task.id, status: newStatus);
    result.fold(onOk: (updated) => _replace(updated), onErr: (_) {});
  }

  /// Updates a task in place when it succeeds.
  Future<Failure?> update(
    int id, {
    String? title,
    String? description,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) async {
    final result = await _repository.update(
      id,
      title: title,
      description: description,
      priority: priority,
      dueAt: dueAt,
      projectId: projectId,
    );
    return result.fold(
      onOk: (updated) {
        _replace(updated);
        return null;
      },
      onErr: (failure) async {
        await refresh();
        return failure;
      },
    );
  }

  /// Deletes a task, removing it from the current list optimistically.
  Future<Failure?> delete(int id) async {
    final current = state;
    if (current is TasksLoaded) {
      state = current.copyWithTasks(
        current.tasks.where((t) => t.id != id).toList(),
      );
    }
    final result = await _repository.delete(id);
    return result.fold(
      onOk: (_) => null,
      onErr: (failure) async {
        await refresh();
        return failure;
      },
    );
  }

  void _replace(Task updated) {
    final current = state;
    if (current is! TasksLoaded) {
      return;
    }
    state = current.copyWithTasks([
      for (final t in current.tasks)
        if (t.id == updated.id) updated else t,
    ]);
  }
}

final tasksNotifierProvider = NotifierProvider<TasksNotifier, TasksState>(
  TasksNotifier.new,
);
