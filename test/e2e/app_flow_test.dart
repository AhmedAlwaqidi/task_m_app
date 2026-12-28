import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_m_app/app.dart';
import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/router/app_router.dart';
import 'package:task_m_app/core/router/routes.dart';
import 'package:task_m_app/features/auth/domain/entities/user.dart';
import 'package:task_m_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:task_m_app/features/auth/presentation/screens/login_screen.dart';
import 'package:task_m_app/features/auth/presentation/screens/profile_screen.dart';
import 'package:task_m_app/features/projects/domain/entities/project.dart';
import 'package:task_m_app/features/projects/presentation/providers/project_providers.dart';
import 'package:task_m_app/features/tasks/domain/entities/project_ref.dart';
import 'package:task_m_app/features/tasks/domain/entities/task.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_priority.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_status.dart';
import 'package:task_m_app/features/tasks/presentation/providers/task_providers.dart';
import 'package:task_m_app/features/tasks/presentation/screens/task_form_screen.dart';

import '../fakes.dart';

const _user = User(id: 1, name: 'Ada', email: 'ada@example.com');

Task _task(int id, {TaskStatus status = TaskStatus.todo}) => Task(
  id: id,
  title: 'Task $id',
  status: status,
  priority: TaskPriority.medium,
  project: const ProjectRef(id: 1, name: 'Project 1', color: '#3B82F6'),
);

Project _project(int id) => Project(
  id: id,
  name: 'Project $id',
  color: '#3B82F6',
  isArchived: false,
  tasksCount: 0,
);

void main() {
  late FakeAuthRepository authRepo;
  late FakeTaskRepository taskRepo;
  late FakeProjectRepository projectRepo;

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    void Function()? setup,
  }) async {
    authRepo = FakeAuthRepository();
    taskRepo = FakeTaskRepository();
    projectRepo = FakeProjectRepository();
    setup?.call();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        taskRepositoryProvider.overrideWithValue(taskRepo),
        projectRepositoryProvider.overrideWithValue(projectRepo),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TaskFlowApp(),
      ),
    );
    await tester.pump();
    return container;
  }

  testWidgets('login → projects → create project → open tasks → create task', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Err(UnauthenticatedFailure());
        authRepo.loginResult = const Ok(_user);
      },
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'ada@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('No projects yet'), findsOneWidget);

    projectRepo.createResult = Ok(_project(5));
    projectRepo.listResult = Ok([
      const Project(
        id: 5,
        name: 'Inbox',
        color: '#3B82F6',
        isArchived: false,
        tasksCount: 0,
      ),
    ]);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Inbox');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Inbox'), findsOneWidget);
    expect(projectRepo.createCalls.single['name'], 'Inbox');

    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();
    expect(find.text('No tasks yet'), findsOneWidget);

    taskRepo.createResult = Ok(
      const Task(
        id: 99,
        title: 'Write E2E test',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        project: ProjectRef(id: 5, name: 'Inbox', color: '#3B82F6'),
      ),
    );
    taskRepo.listResult = Ok([
      const Task(
        id: 99,
        title: 'Write E2E test',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        project: ProjectRef(id: 5, name: 'Inbox', color: '#3B82F6'),
      ),
    ]);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(TaskFormScreen), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Write E2E test',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Write E2E test'), findsOneWidget);
    expect(taskRepo.createCalls, ['Write E2E test']);
  });

  testWidgets('task description shows in the tile and opens on tap', (
    tester,
  ) async {
    const longDescription =
        'Buy milk, eggs and bread, then walk the dog and water the plants.';
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([
          const Task(
            id: 1,
            title: 'Groceries',
            description: longDescription,
            status: TaskStatus.todo,
            priority: TaskPriority.medium,
          ),
          const Task(
            id: 2,
            title: 'No description here',
            status: TaskStatus.todo,
            priority: TaskPriority.low,
          ),
        ]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();

    expect(find.text(longDescription), findsOneWidget);
    expect(find.text('No description here'), findsOneWidget);

    await tester.tap(find.text(longDescription));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsNWidgets(2));
    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.text('No description'), findsNothing);
  });

  testWidgets('authenticated session shows tasks and logs out from profile', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    expect(find.text('Task 1'), findsOneWidget);

    container.read(routerProvider).go(Routes.profile);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(authRepo.logoutCalls, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('project menu delete confirm: cancel keeps the project', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete project?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Project 1'), findsOneWidget);
    expect(projectRepo.deleteCalls, isEmpty);
  });

  testWidgets('project menu delete confirm: confirming deletes', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(projectRepo.deleteCalls, [1]);
    expect(find.text('No projects yet'), findsOneWidget);
  });

  testWidgets('project menu archive confirm: cancel makes no update call', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.text('Archive project?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(projectRepo.updateCalls, isEmpty);
    expect(projectRepo.deleteCalls, isEmpty);
  });

  testWidgets('project swipe left shows delete confirm: cancel keeps it', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Project 1'), const Offset(-480, 0));
    await tester.pumpAndSettle();

    expect(find.text('Delete project?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Project 1'), findsOneWidget);
    expect(projectRepo.deleteCalls, isEmpty);
  });

  testWidgets('task tile right swipe opens the edit screen', (tester) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Task 1'), const Offset(480, 0));
    await tester.pumpAndSettle();

    expect(find.byType(TaskFormScreen), findsOneWidget);
    expect(find.text('Edit task'), findsOneWidget);
    expect(taskRepo.updateCalls, isEmpty);
  });

  testWidgets('task tile left swipe shows delete confirm: cancel keeps it', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Task 1'), const Offset(-480, 0));
    await tester.pumpAndSettle();

    expect(find.text('Delete task?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Task 1'), findsOneWidget);
    expect(taskRepo.deleteCalls, isEmpty);
  });

  testWidgets('task tile left swipe confirm: confirming deletes', (
    tester,
  ) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Task 1'), const Offset(-480, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(taskRepo.deleteCalls, [1]);
    expect(find.text('No tasks yet'), findsOneWidget);
  });

  testWidgets('task form create calls create and pops back', (tester) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(TaskFormScreen), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Write tests',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description (optional)'),
      'Cover the new flows',
    );
    taskRepo.createResult = Ok(
      const Task(
        id: 10,
        title: 'Write tests',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
      ),
    );
    taskRepo.listResult = Ok([
      const Task(
        id: 10,
        title: 'Write tests',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        project: ProjectRef(id: 1, name: 'Project 1', color: '#3B82F6'),
      ),
    ]);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
    await tester.pumpAndSettle();

    expect(taskRepo.createCalls.single, 'Write tests');
    expect(taskRepo.updateCalls, isEmpty);
    expect(find.byType(TaskFormScreen), findsNothing);
    expect(find.text('Write tests'), findsOneWidget);
  });

  testWidgets('task form edit calls update and pops back', (tester) async {
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        projectRepo.listResult = Ok([_project(1)]);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Project 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Task 1'), const Offset(480, 0));
    await tester.pumpAndSettle();

    expect(find.byType(TaskFormScreen), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Task 1'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task 1'),
      'Renamed from form',
    );
    taskRepo.updateResult = Ok(_task(1));
    taskRepo.listResult = Ok([
      Task(
        id: 1,
        title: 'Renamed from form',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
        project: const ProjectRef(id: 1, name: 'Project 1', color: '#3B82F6'),
      ),
    ]);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(taskRepo.updateCalls.single['id'], 1);
    expect(taskRepo.updateCalls.single['title'], 'Renamed from form');
    expect(taskRepo.createCalls, isEmpty);
    expect(find.byType(TaskFormScreen), findsNothing);
  });
}
