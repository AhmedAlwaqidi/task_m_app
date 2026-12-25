// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get loginTitle => 'Welcome Back';

  @override
  String get loginSubtitle => 'Sign in to manage your tasks';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginButton => 'Sign In';

  @override
  String get noAccountText => 'Don\'t have an account?';

  @override
  String get registerLink => 'Register';

  @override
  String get registerTitle => 'Create Account';

  @override
  String get registerSubtitle => 'Join TaskFlow to stay organized';

  @override
  String get nameLabel => 'Full Name';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get registerButton => 'Create Account';

  @override
  String get alreadyHaveAccountText => 'Already have an account?';

  @override
  String get loginLink => 'Login';

  @override
  String get logoutButton => 'Log Out';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get noTasksText => 'No tasks yet. Create one to get started!';

  @override
  String get noProjectsText =>
      'No projects yet. Create one to organize your tasks!';

  @override
  String get createTaskButton => 'New Task';

  @override
  String get createProjectButton => 'New Project';

  @override
  String get editTaskTitle => 'Edit Task';

  @override
  String get createTaskTitle => 'New Task';

  @override
  String get editProjectTitle => 'Edit Project';

  @override
  String get createProjectTitle => 'New Project';

  @override
  String get saveButton => 'Save';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get deleteButton => 'Delete';

  @override
  String get errorOccurred => 'An error occurred. Please try again.';

  @override
  String get retryButton => 'Retry';

  @override
  String get networkError => 'No internet connection.';

  @override
  String get timeoutError => 'Request timed out.';

  @override
  String get serverError => 'Server error. Please try again later.';

  @override
  String get unauthenticatedError =>
      'Your session has expired. Please sign in again.';

  @override
  String get notFoundError => 'The requested resource was not found.';

  @override
  String get validationError => 'Please check your input.';
}
