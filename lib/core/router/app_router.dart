import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/notifiers/auth_notifier.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/profile_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/projects/domain/entities/project.dart';
import '../../features/projects/presentation/screens/projects_screen.dart';
import '../../features/tasks/domain/entities/task.dart';
import '../../features/tasks/presentation/screens/task_form_screen.dart';
import '../../features/tasks/presentation/screens/tasks_screen.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: Routes.splash,
    redirect: (context, state) {
      final isSplash = state.uri.path == Routes.splash;
      final isLogin = state.uri.path == Routes.login;
      final isRegister = state.uri.path == Routes.register;
      final isAuthRoute = isLogin || isRegister;

      return switch (authState) {
        AuthUnknown() => isSplash ? null : Routes.splash,
        AuthAuthenticated() => isSplash || isAuthRoute ? Routes.projects : null,
        AuthUnauthenticated() => isAuthRoute ? null : Routes.login,
      };
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: Routes.tasks,
        builder: (context, state) => const TasksScreen(),
      ),
      GoRoute(
        path: Routes.taskNew,
        builder: (context, state) => TaskFormScreen(
          projectId: state.extra is int ? state.extra as int : null,
        ),
      ),
      GoRoute(
        path: Routes.taskEdit,
        builder: (context, state) => TaskFormScreen(
          taskId: int.tryParse(state.pathParameters['id'] ?? ''),
          task: state.extra is Task ? state.extra as Task : null,
        ),
      ),
      GoRoute(
        path: Routes.projects,
        builder: (context, state) => const ProjectsScreen(),
      ),
      GoRoute(
        path: Routes.projectTasks,
        builder: (context, state) => TasksScreen(
          projectId: int.tryParse(state.pathParameters['id'] ?? ''),
          projectName: state.extra is Project
              ? (state.extra as Project).name
              : null,
        ),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});
