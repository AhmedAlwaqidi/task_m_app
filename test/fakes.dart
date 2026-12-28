import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/features/auth/domain/entities/user.dart';
import 'package:task_m_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:task_m_app/features/projects/domain/entities/project.dart';
import 'package:task_m_app/features/projects/domain/repositories/project_repository.dart';
import 'package:task_m_app/features/tasks/domain/entities/task.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_priority.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_status.dart';
import 'package:task_m_app/features/tasks/domain/repositories/task_repository.dart';

/// Programmable in-memory [TaskRepository] for tests.
final class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({this.listResult, this.createResult, this.updateResult});

  Result<List<Task>, Failure>? listResult;
  Result<Task, Failure>? createResult;
  Result<Task, Failure>? updateResult;
  Result<void, Failure> deleteResult = const Ok(null);

  final List<Map<String, dynamic>> listCalls = [];
  final List<String> createCalls = [];
  final List<Map<String, dynamic>> updateCalls = [];
  final List<int> deleteCalls = [];

  @override
  Future<Result<List<Task>, Failure>> list({
    int page = 1,
    Map<String, dynamic> query = const {},
  }) async {
    listCalls.add({'page': page, ...query});
    return listResult ?? const Ok([]);
  }

  @override
  Future<Result<Task, Failure>> get(int id) async =>
      Err(const NotFoundFailure());

  @override
  Future<Result<Task, Failure>> create({
    required String title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueAt,
    int? projectId,
  }) async {
    createCalls.add(title);
    return createResult ??
        Ok(
          Task(
            id: 99,
            title: title,
            description: description,
            status: status ?? TaskStatus.todo,
            priority: priority ?? TaskPriority.medium,
            dueAt: dueAt,
          ),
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
  }) async {
    updateCalls.add({
      'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (priority != null) 'priority': priority,
      if (dueAt != null) 'due_at': dueAt,
    });
    return updateResult ?? Err(const ServerFailure());
  }

  @override
  Future<Result<void, Failure>> delete(int id) async {
    deleteCalls.add(id);
    return deleteResult;
  }
}

/// Programmable in-memory [ProjectRepository] for tests.
final class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository({this.listResult});

  Result<List<Project>, Failure>? listResult;
  Result<Project, Failure> createResult = Err(const ServerFailure());
  Result<Project, Failure> updateResult = Err(const ServerFailure());
  Result<void, Failure> deleteResult = const Ok(null);

  final List<Map<String, dynamic>> listCalls = [];
  final List<Map<String, dynamic>> createCalls = [];
  final List<Map<String, dynamic>> updateCalls = [];
  final List<int> deleteCalls = [];

  @override
  Future<Result<List<Project>, Failure>> list({
    int page = 1,
    Map<String, dynamic> query = const {},
  }) async {
    listCalls.add({'page': page, ...query});
    return listResult ?? const Ok([]);
  }

  @override
  Future<Result<Project, Failure>> get(int id) async =>
      Err(const NotFoundFailure());

  @override
  Future<Result<Project, Failure>> create({
    required String name,
    String? color,
    bool? isArchived,
  }) async {
    createCalls.add({
      'name': name,
      if (color != null) 'color': color,
      if (isArchived != null) 'is_archived': isArchived,
    });
    return createResult;
  }

  @override
  Future<Result<Project, Failure>> update(
    int id, {
    String? name,
    String? color,
    bool? isArchived,
  }) async {
    updateCalls.add({
      'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (isArchived != null) 'is_archived': isArchived,
    });
    return updateResult;
  }

  @override
  Future<Result<void, Failure>> delete(int id) async {
    deleteCalls.add(id);
    return deleteResult;
  }
}

/// Programmable in-memory [AuthRepository] for tests.
final class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.meResult});

  Result<User, Failure>? meResult;
  Result<User, Failure> loginResult = Err(const ServerFailure());
  Result<User, Failure> registerResult = Err(const ServerFailure());
  Result<User, Failure> updateProfileResult = Err(const ServerFailure());
  Result<void, Failure> logoutResult = const Ok(null);

  int loginCalls = 0;
  int registerCalls = 0;
  int meCalls = 0;
  int logoutCalls = 0;
  int updateProfileCalls = 0;

  @override
  Future<Result<User, Failure>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    return registerResult;
  }

  @override
  Future<Result<User, Failure>> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    return loginResult;
  }

  @override
  Future<Result<User, Failure>> me() async {
    meCalls++;
    return meResult ?? Err(const UnauthenticatedFailure());
  }

  @override
  Future<Result<void, Failure>> logout() async {
    logoutCalls++;
    return logoutResult;
  }

  @override
  Future<Result<User, Failure>> updateProfile({
    String? name,
    String? email,
  }) async {
    updateProfileCalls++;
    return updateProfileResult;
  }
}
