import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/features/tasks/domain/entities/task.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_priority.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_status.dart';
import 'package:task_m_app/features/tasks/domain/repositories/task_repository.dart';
import 'package:task_m_app/features/tasks/presentation/notifiers/tasks_notifier.dart';
import 'package:task_m_app/features/tasks/presentation/providers/task_providers.dart';

import '../../fakes.dart';

Task _task(int id, {TaskStatus status = TaskStatus.todo}) => Task(
  id: id,
  title: 'Task $id',
  status: status,
  priority: TaskPriority.medium,
);

TasksLoaded _loaded(ProviderContainer container) =>
    container.read(tasksNotifierProvider) as TasksLoaded;

void main() {
  late FakeTaskRepository repo;
  late ProviderContainer container;

  ProviderContainer buildContainer() {
    repo = FakeTaskRepository();
    final c = ProviderContainer(
      overrides: [taskRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('TasksNotifier', () {
    test('build starts in loading state', () {
      container = buildContainer();
      expect(container.read(tasksNotifierProvider), isA<TasksLoading>());
    });

    test('refresh loads first page into loaded state', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1), _task(2)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      final state = _loaded(container);
      expect(state.tasks.map((t) => t.id), [1, 2]);
      expect(state.hasMore, isTrue);
      expect(state.furtherLoading, isFalse);
      expect(repo.listCalls.single['page'], 1);
    });

    test('refresh surfaces error state on failure', () async {
      container = buildContainer();
      repo.listResult = const Err(NetworkFailure());
      await container.read(tasksNotifierProvider.notifier).refresh();
      final state = container.read(tasksNotifierProvider);
      expect(state, isA<TasksError>());
      expect((state as TasksError).failure.code, 'network');
    });

    test('loadMore appends next page and updates hasMore', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.listResult = Ok([_task(2)]);
      await container.read(tasksNotifierProvider.notifier).loadMore();
      expect(_loaded(container).tasks.map((t) => t.id), [1, 2]);
      expect(_loaded(container).hasMore, isTrue);
      expect(repo.listCalls.last['page'], 2);
    });

    test('loadMore is a no-op when hasMore is false', () async {
      container = buildContainer();
      repo.listResult = const Ok([]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      await container.read(tasksNotifierProvider.notifier).loadMore();
      expect(repo.listCalls.length, 1);
    });

    test('loadMore keeps list intact on error', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.listResult = const Err(ServerFailure());
      await container.read(tasksNotifierProvider.notifier).loadMore();
      expect(_loaded(container).tasks.map((t) => t.id), [1]);
      expect(_loaded(container).hasMore, isTrue);
    });

    test('applyFilters reloads with query params', () async {
      container = buildContainer();
      repo.listResult = Ok([]);
      await container
          .read(tasksNotifierProvider.notifier)
          .applyFilters(
            const TaskFilters(
              status: TaskStatus.todo,
              priority: TaskPriority.high,
              projectId: 3,
              search: 'abc',
            ),
          );
      final call = repo.listCalls.single;
      expect(call['page'], 1);
      expect(call['status'], 'todo');
      expect(call['priority'], 'high');
      expect(call['project_id'], 3);
      expect(call['search'], 'abc');
    });

    test('create posts with todo status and refreshes list', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.listResult = Ok([_task(1), _task(99)]);
      final failure = await container
          .read(tasksNotifierProvider.notifier)
          .create(title: 'New', priority: TaskPriority.high);
      expect(failure, isNull);
      expect(repo.createCalls, ['New']);
      expect(_loaded(container).tasks.map((t) => t.id), [1, 99]);
    });

    test('create returns failure without refresh when API rejects', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.createResult = const Err(ValidationFailure(fieldErrors: {}));
      final failure = await container
          .read(tasksNotifierProvider.notifier)
          .create(title: 'Bad');
      expect(failure, isA<ValidationFailure>());
      expect(repo.listCalls.length, 1);
    });

    test('toggleDone flips todo to done in place', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.updateResult = Ok(_task(1, status: TaskStatus.done));
      await container.read(tasksNotifierProvider.notifier).toggleDone(_task(1));
      expect(_loaded(container).tasks.single.status, TaskStatus.done);
    });

    test('delete removes optimistically and restores on failure', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1), _task(2)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      repo.deleteResult = const Err(ServerFailure());
      repo.listResult = Ok([_task(1), _task(2)]);
      await container.read(tasksNotifierProvider.notifier).delete(1);
      expect(repo.deleteCalls, [1]);
      expect(_loaded(container).tasks.map((t) => t.id), [1, 2]);
    });

    test('delete removes permanently on success', () async {
      container = buildContainer();
      repo.listResult = Ok([_task(1), _task(2)]);
      await container.read(tasksNotifierProvider.notifier).refresh();
      await container.read(tasksNotifierProvider.notifier).delete(1);
      expect(_loaded(container).tasks.map((t) => t.id), [2]);
      expect(repo.listCalls.length, 1);
    });
  });
}
