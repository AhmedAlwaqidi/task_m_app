import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_m_app/app.dart';
import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/features/auth/domain/entities/user.dart';
import 'package:task_m_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:task_m_app/features/auth/presentation/screens/login_screen.dart';
import 'package:task_m_app/features/auth/presentation/screens/profile_screen.dart';
import 'package:task_m_app/features/projects/domain/entities/project.dart';
import 'package:task_m_app/features/projects/presentation/providers/project_providers.dart';
import 'package:task_m_app/features/tasks/domain/entities/task.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_priority.dart';
import 'package:task_m_app/features/tasks/domain/entities/task_status.dart';
import 'package:task_m_app/features/tasks/presentation/providers/task_providers.dart';

import '../fakes.dart';

const _user = User(id: 1, name: 'Ada', email: 'ada@example.com');

Task _task(int id, {TaskStatus status = TaskStatus.todo}) => Task(
  id: id,
  title: 'Task $id',
  status: status,
  priority: TaskPriority.medium,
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

  Future<void> pumpApp(WidgetTester tester, {void Function()? setup}) async {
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
  }

  testWidgets('login → tasks → create task → projects → create project', (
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

    expect(find.text('No tasks yet'), findsOneWidget);

    taskRepo.listResult = Ok([_task(1), _task(2)]);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Write E2E test',
    );
    taskRepo.createResult = Ok(
      const Task(
        id: 99,
        title: 'Write E2E test',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
      ),
    );
    taskRepo.listResult = Ok([
      ...[_task(1), _task(2)],
      const Task(
        id: 99,
        title: 'Write E2E test',
        status: TaskStatus.todo,
        priority: TaskPriority.medium,
      ),
    ]);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Write E2E test'), findsOneWidget);
    expect(taskRepo.createCalls, ['Write E2E test']);

    await tester.tap(find.byIcon(Icons.folder_outlined));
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
    await pumpApp(
      tester,
      setup: () {
        authRepo.meResult = const Ok(_user);
        taskRepo.listResult = Ok([_task(1)]);
      },
    );
    await tester.pumpAndSettle();

    expect(find.text('Task 1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(authRepo.logoutCalls, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
