import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:task_m_app/core/error/error.dart';

import '../../domain/entities/user.dart';
import '../providers/auth_providers.dart';

/// The authentication state machine.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// No session has been established yet.
final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

/// The user is signed in and [user] holds their profile.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.user});

  final User user;

  @override
  List<Object?> get props => [user];
}

/// The user is signed out or the session was invalidated.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// The auth notifier manages the session lifecycle.
final class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthUnknown();

  /// Restores the session on app start.
  Future<void> restore() async {
    final result = await ref.read(authRepositoryProvider).me();
    result.fold(
      onOk: (user) => state = AuthAuthenticated(user: user),
      onErr: (failure) {
        if (failure is UnauthenticatedFailure) {
          state = const AuthUnauthenticated();
        }
      },
    );
  }

  Future<Failure?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, password: password);
    return result.fold(
      onOk: (user) {
        state = AuthAuthenticated(user: user);
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  Future<Failure?> login({
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    return result.fold(
      onOk: (user) {
        state = AuthAuthenticated(user: user);
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  /// Updates the authenticated user's profile and refreshes the state.
  Future<Failure?> updateProfile({String? name, String? email}) async {
    final result = await ref
        .read(authRepositoryProvider)
        .updateProfile(name: name, email: email);
    return result.fold(
      onOk: (user) {
        state = AuthAuthenticated(user: user);
        return null;
      },
      onErr: (failure) => failure,
    );
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthUnauthenticated();
  }

  /// Forces the session to end without an API call. Used by the
  /// [AuthInterceptor] when the backend returns 401 mid-session.
  void forceUnauthenticated() {
    state = const AuthUnauthenticated();
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
