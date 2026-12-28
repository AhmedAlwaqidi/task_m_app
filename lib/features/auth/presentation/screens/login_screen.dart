import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/router/routes.dart';
import 'package:task_m_app/core/widgets/widgets.dart';

import '../notifiers/auth_notifier.dart';

/// The login form screen.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  AuthFailureType? _failureType;
  Map<String, String> _fieldErrors = const {};
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (_, next) {
      if (next is AuthAuthenticated && mounted) {
        context.go(Routes.projects);
      }
    });

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sign in',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 24),
                  if (_failureType != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _fieldErrors.values.isNotEmpty
                            ? _fieldErrors.values.first
                            : 'Please correct the highlighted fields.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  _emailField(),
                  const SizedBox(height: 16),
                  _passwordField(),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Sign in',
                    isLoading: _isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: () => context.push(Routes.register),
                        child: const Text('Register'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emailField() {
    return AppTextField(
      controller: _emailCtrl,
      onChanged: (_) {},
      label: 'Email',
      keyboardType: TextInputType.emailAddress,
      prefixIcon: Icons.email_outlined,
      validator: (v) {
        if (v == null || v.isEmpty) return 'Email is required';
        if (!v.contains('@')) return 'Enter a valid email';
        return null;
      },
    );
  }

  Widget _passwordField() {
    return AppTextField(
      controller: _passwordCtrl,
      onChanged: (_) {},
      label: 'Password',
      obscure: true,
      prefixIcon: Icons.lock_outline,
      validator: (v) =>
          (v == null || v.isEmpty) ? 'Password is required' : null,
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _failureType = null;
      _fieldErrors = const {};
    });
    final failure = await ref
        .read(authNotifierProvider.notifier)
        .login(email: _emailCtrl.text, password: _passwordCtrl.text);
    if (!mounted) return;
    if (failure is ValidationFailure) {
      setState(() {
        _failureType = AuthFailureType.validation;
        _fieldErrors = {
          for (final entry in failure.fieldErrors.entries)
            entry.key: entry.value.first,
        };
      });
      _formKey.currentState?.validate();
    } else if (failure != null) {
      setState(() {
        _failureType = AuthFailureType.auth;
        _fieldErrors = {'form': failure.message};
      });
    }
    setState(() => _isLoading = false);
  }
}

enum AuthFailureType { validation, auth }
