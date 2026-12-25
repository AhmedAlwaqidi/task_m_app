import 'package:task_m_app/core/error/error.dart';

import '../entities/project.dart';

/// Filters for listing projects (API_SPEC §5.3).
class ProjectFilters {
  const ProjectFilters({this.includeArchived = false, this.search});

  final bool includeArchived;
  final String? search;

  Map<String, dynamic> toQuery() {
    return {
      'is_archived': includeArchived,
      if (search != null && search!.isNotEmpty) 'search': search,
    };
  }
}

abstract interface class ProjectRepository {
  /// Returns a page of projects.
  Future<Result<List<Project>, Failure>> list({
    int page,
    Map<String, dynamic> query,
  });

  Future<Result<Project, Failure>> get(int id);

  Future<Result<Project, Failure>> create({
    required String name,
    String? color,
    bool? isArchived,
  });

  Future<Result<Project, Failure>> update(
    int id, {
    String? name,
    String? color,
    bool? isArchived,
  });

  Future<Result<void, Failure>> delete(int id);
}
