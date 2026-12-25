import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/features/projects/domain/entities/project.dart';
import 'package:task_m_app/features/projects/domain/repositories/project_repository.dart';
import 'package:task_m_app/features/projects/presentation/notifiers/projects_notifier.dart';
import 'package:task_m_app/features/projects/presentation/providers/project_providers.dart';

import '../../fakes.dart';

Project _project(int id, {bool archived = false}) => Project(
  id: id,
  name: 'Project $id',
  color: '#3B82F6',
  isArchived: archived,
  tasksCount: 0,
);

ProjectsLoaded _loaded(ProviderContainer container) =>
    container.read(projectsNotifierProvider) as ProjectsLoaded;

void main() {
  late FakeProjectRepository repo;
  late ProviderContainer container;

  ProviderContainer buildContainer() {
    repo = FakeProjectRepository();
    final c = ProviderContainer(
      overrides: [projectRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('ProjectsNotifier', () {
    test('build starts in loading state', () {
      container = buildContainer();
      expect(container.read(projectsNotifierProvider), isA<ProjectsLoading>());
    });

    test('refresh loads page with is_archived filter', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      expect(_loaded(container).projects.single.id, 1);
      expect(repo.listCalls.single['page'], 1);
      expect(repo.listCalls.single['is_archived'], false);
    });

    test('refresh sets hasMore when list is not empty', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      expect(_loaded(container).hasMore, isTrue);
    });

    test('refresh clears hasMore when list is empty', () async {
      container = buildContainer();
      repo.listResult = const Ok([]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      expect(_loaded(container).hasMore, isFalse);
    });

    test('loadMore appends next page', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.listResult = Ok([_project(2)]);
      await container.read(projectsNotifierProvider.notifier).loadMore();
      expect(_loaded(container).projects.map((p) => p.id), [1, 2]);
      expect(repo.listCalls.last['page'], 2);
    });

    test('loadMore keeps current list and hasMore on error', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.listResult = const Err(ServerFailure());
      await container.read(projectsNotifierProvider.notifier).loadMore();
      expect(_loaded(container).projects.map((p) => p.id), [1]);
      expect(_loaded(container).hasMore, isTrue);
    });

    test('applyFilters switches include_archived query', () async {
      container = buildContainer();
      repo.listResult = const Ok([]);
      container
          .read(projectsNotifierProvider.notifier)
          .applyFilters(const ProjectFilters(includeArchived: true));
      await Future<void>.delayed(Duration.zero);
      expect(repo.listCalls.single['is_archived'], true);
    });

    test('create returns null failure and refreshes on success', () async {
      container = buildContainer();
      repo.listResult = const Ok([]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.createResult = Ok(_project(5));
      repo.listResult = Ok([_project(5)]);
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .create(name: 'New', color: '#EF4444');
      expect(failure, isNull);
      expect(repo.createCalls.single, {'name': 'New', 'color': '#EF4444'});
      await Future<void>.delayed(Duration.zero);
      expect(_loaded(container).projects.single.id, 5);
    });

    test('create returns failure without refresh on error', () async {
      container = buildContainer();
      repo.listResult = const Ok([]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .create(name: 'Bad');
      expect(failure, isA<ServerFailure>());
      expect(repo.listCalls.length, 1);
    });

    test('rename updates and refreshes on success', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.updateResult = Ok(_project(1));
      repo.listResult = Ok([_project(1, archived: false)]);
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .rename(1, 'Renamed');
      expect(failure, isNull);
      expect(repo.updateCalls.single, {'id': 1, 'name': 'Renamed'});
      expect(_loaded(container).projects.single.id, 1);
    });

    test('toggleArchived replaces project in place', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.updateResult = Ok(_project(1, archived: true));
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .toggleArchived(_project(1));
      expect(failure, isNull);
      expect(repo.updateCalls.single, {'id': 1, 'is_archived': true});
      expect(_loaded(container).projects.single.isArchived, isTrue);
      expect(repo.listCalls.length, 1);
    });

    test('delete removes optimistically; restores on error', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1), _project(2)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      repo.deleteResult = const Err(ServerFailure());
      repo.listResult = Ok([_project(1), _project(2)]);
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .delete(1);
      expect(failure, isA<ServerFailure>());
      await Future<void>.delayed(Duration.zero);
      expect(_loaded(container).projects.map((p) => p.id), [1, 2]);
    });

    test('delete succeeds silently on success', () async {
      container = buildContainer();
      repo.listResult = Ok([_project(1), _project(2)]);
      await container.read(projectsNotifierProvider.notifier).refresh();
      final failure = await container
          .read(projectsNotifierProvider.notifier)
          .delete(1);
      expect(failure, isNull);
      expect(_loaded(container).projects.map((p) => p.id), [2]);
    });
  });
}
