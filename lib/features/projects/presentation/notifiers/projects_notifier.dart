import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:task_m_app/core/error/error.dart';

import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../providers/project_providers.dart';

sealed class ProjectsState {
  const ProjectsState();
}

final class ProjectsLoading extends ProjectsState {
  const ProjectsLoading();
}

final class ProjectsLoaded extends ProjectsState {
  const ProjectsLoaded({
    required this.projects,
    this.furtherLoading = false,
    this.hasMore = false,
  });

  final List<Project> projects;
  final bool furtherLoading;
  final bool hasMore;

  ProjectsLoaded copyWithProjects(List<Project> projects) {
    return ProjectsLoaded(
      projects: projects,
      furtherLoading: furtherLoading,
      hasMore: hasMore,
    );
  }
}

final class ProjectsError extends ProjectsState {
  const ProjectsError(this.failure);

  final Failure failure;
}

final class ProjectsNotifier extends Notifier<ProjectsState> {
  ProjectRepository get _repository => ref.read(projectRepositoryProvider);

  ProjectFilters _filters = const ProjectFilters();
  int _currentPage = 1;

  @override
  ProjectsState build() => const ProjectsLoading();

  Future<void> refresh() async {
    _currentPage = 1;
    final result = await _repository.list(page: 1, query: _filters.toQuery());
    result.fold(
      onOk: (projects) {
        state = ProjectsLoaded(
          projects: projects,
          hasMore: projects.isNotEmpty,
        );
      },
      onErr: (failure) => state = ProjectsError(failure),
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! ProjectsLoaded ||
        current.furtherLoading ||
        !current.hasMore) {
      return;
    }
    state = ProjectsLoaded(
      projects: current.projects,
      furtherLoading: true,
      hasMore: current.hasMore,
    );
    final result = await _repository.list(
      page: _currentPage + 1,
      query: _filters.toQuery(),
    );
    result.fold(
      onOk: (projects) {
        _currentPage += 1;
        final updated = [...current.projects, ...projects];
        state = ProjectsLoaded(projects: updated, hasMore: projects.isNotEmpty);
      },
      onErr: (failure) {
        state = ProjectsLoaded(projects: current.projects, hasMore: true);
      },
    );
  }

  void applyFilters(ProjectFilters filters) {
    _filters = filters;
    refresh();
  }

  Future<Failure?> create({required String name, String? color}) async {
    final result = await _repository.create(name: name, color: color);
    return result.fold(
      onOk: (_) {
        refresh();
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  Future<Failure?> rename(int id, String name) async {
    final result = await _repository.update(id, name: name);
    return result.fold(
      onOk: (_) {
        refresh();
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  Future<Failure?> toggleArchived(Project project) async {
    final result = await _repository.update(
      project.id,
      isArchived: !project.isArchived,
    );
    return result.fold(
      onOk: (updated) {
        _replace(updated);
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  Future<Failure?> delete(int id) async {
    final current = state;
    if (current is ProjectsLoaded) {
      state = current.copyWithProjects(
        current.projects.where((p) => p.id != id).toList(),
      );
    }
    final result = await _repository.delete(id);
    return result.fold(
      onOk: (_) => null,
      onErr: (failure) {
        refresh();
        return failure;
      },
    );
  }

  void _replace(Project project) {
    final current = state;
    if (current is! ProjectsLoaded) {
      return;
    }
    state = current.copyWithProjects(
      current.projects.map((p) => p.id == project.id ? project : p).toList(),
    );
  }
}

final projectsNotifierProvider =
    NotifierProvider<ProjectsNotifier, ProjectsState>(ProjectsNotifier.new);
