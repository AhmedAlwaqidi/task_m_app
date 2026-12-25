import 'package:task_m_app/core/error/error.dart';

import '../entities/user.dart';

/// The contract for authentication operations.
abstract interface class AuthRepository {
  /// Registers a new account and returns the created user.
  Future<Result<User, Failure>> register({
    required String name,
    required String email,
    required String password,
  });

  /// Authenticates with email and password; returns the user on success.
  Future<Result<User, Failure>> login({
    required String email,
    required String password,
  });

  /// Fetches the currently authenticated user's profile.
  Future<Result<User, Failure>> me();

  /// Invalidates the current session.
  Future<Result<void, Failure>> logout();

  /// Updates the authenticated user's profile.
  Future<Result<User, Failure>> updateProfile({String? name, String? email});
}
