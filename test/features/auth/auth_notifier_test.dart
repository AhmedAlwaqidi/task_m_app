import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/features/auth/domain/entities/user.dart';
import 'package:task_m_app/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:task_m_app/features/auth/presentation/providers/auth_providers.dart';

import '../../fakes.dart';

const _user = User(id: 1, name: 'Ada', email: 'ada@example.com');

void main() {
  late FakeAuthRepository repo;
  late ProviderContainer container;

  ProviderContainer buildContainer() {
    repo = FakeAuthRepository();
    final c = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('AuthNotifier', () {
    test('build starts unknown', () {
      container = buildContainer();
      expect(container.read(authNotifierProvider), isA<AuthUnknown>());
    });

    test('restore authenticates when me() succeeds', () async {
      container = buildContainer();
      repo.meResult = const Ok(_user);
      await container.read(authNotifierProvider.notifier).restore();
      final state = container.read(authNotifierProvider);
      expect(state, isA<AuthAuthenticated>());
      expect((state as AuthAuthenticated).user, _user);
    });

    test('restore signs out on unauthenticated failure', () async {
      container = buildContainer();
      await container.read(authNotifierProvider.notifier).restore();
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });

    test('restore keeps unknown on non-auth failures', () async {
      container = buildContainer();
      repo.meResult = const Err(NetworkFailure());
      await container.read(authNotifierProvider.notifier).restore();
      expect(container.read(authNotifierProvider), isA<AuthUnknown>());
    });

    test('login authenticates and returns null on success', () async {
      container = buildContainer();
      repo.loginResult = const Ok(_user);
      final failure = await container
          .read(authNotifierProvider.notifier)
          .login(email: 'ada@example.com', password: 'secret');
      expect(failure, isNull);
      expect(repo.loginCalls, 1);
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    });

    test('login returns failure and stays unknown on error', () async {
      container = buildContainer();
      repo.loginResult = const Err(ValidationFailure(fieldErrors: {}));
      final failure = await container
          .read(authNotifierProvider.notifier)
          .login(email: 'ada@example.com', password: 'wrong');
      expect(failure, isA<ValidationFailure>());
      expect(container.read(authNotifierProvider), isA<AuthUnknown>());
    });

    test('register authenticates and returns null on success', () async {
      container = buildContainer();
      repo.registerResult = const Ok(_user);
      final failure = await container
          .read(authNotifierProvider.notifier)
          .register(name: 'Ada', email: 'ada@example.com', password: 'secret');
      expect(failure, isNull);
      expect(repo.registerCalls, 1);
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    });

    test('register returns failure on error', () async {
      container = buildContainer();
      final failure = await container
          .read(authNotifierProvider.notifier)
          .register(name: 'Ada', email: 'taken@example.com', password: 'x');
      expect(failure, isA<ServerFailure>());
    });

    test('updateProfile refreshes authenticated user', () async {
      container = buildContainer();
      repo.updateProfileResult = const Ok(
        User(id: 1, name: 'Renamed', email: 'ada@example.com'),
      );
      final failure = await container
          .read(authNotifierProvider.notifier)
          .updateProfile(name: 'Renamed');
      expect(failure, isNull);
      expect(repo.updateProfileCalls, 1);
      final state = container.read(authNotifierProvider) as AuthAuthenticated;
      expect(state.user.name, 'Renamed');
    });

    test('updateProfile returns failure on error', () async {
      container = buildContainer();
      final failure = await container
          .read(authNotifierProvider.notifier)
          .updateProfile(name: 'Nope');
      expect(failure, isA<ServerFailure>());
    });

    test('logout calls repository and signs out', () async {
      container = buildContainer();
      await container.read(authNotifierProvider.notifier).logout();
      expect(repo.logoutCalls, 1);
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });

    test('forceUnauthenticated signs out without an API call', () {
      container = buildContainer();
      container.read(authNotifierProvider.notifier).forceUnauthenticated();
      expect(repo.logoutCalls, 0);
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });
  });
}
