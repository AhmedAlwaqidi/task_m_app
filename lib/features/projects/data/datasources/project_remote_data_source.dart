import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/network/api_client.dart';
import 'package:task_m_app/shared/pagination.dart';

import '../../domain/entities/project.dart';

/// Remote data source for the /projects endpoints.
final class ProjectRemoteDataSource {
  const ProjectRemoteDataSource(this._client);

  final ApiClient _client;

  Future<Result<PaginatedResult<Project>, Failure>> list({
    required int page,
    Map<String, dynamic> query = const {},
  }) {
    return _client.getList<Project>(
      '/projects',
      queryParameters: {...query, 'page': page},
      parser: Project.fromJson,
    );
  }

  Future<Result<Project, Failure>> get(int id) {
    return _client.get<Project>('/projects/$id', parser: Project.fromJson);
  }

  Future<Result<Project, Failure>> create({
    required String name,
    String? color,
    bool? isArchived,
  }) {
    return _client.post<Project>(
      '/projects',
      data: {
        'name': name,
        if (color != null) 'color': color,
        if (isArchived != null) 'is_archived': isArchived,
      },
      parser: Project.fromJson,
    );
  }

  Future<Result<Project, Failure>> update(
    int id, {
    String? name,
    String? color,
    bool? isArchived,
  }) {
    return _client.patch<Project>(
      '/projects/$id',
      data: {
        if (name != null) 'name': name,
        if (color != null) 'color': color,
        if (isArchived != null) 'is_archived': isArchived,
      },
      parser: Project.fromJson,
    );
  }

  Future<Result<void, Failure>> delete(int id) {
    return _client.delete('/projects/$id');
  }
}
