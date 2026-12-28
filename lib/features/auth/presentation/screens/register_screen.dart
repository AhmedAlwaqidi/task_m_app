import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/router/routes.dart';
import 'package:task_m_app/core/widgets/widgets.dart';

import '../notifiers/auth_notifier.dart';

/// The registration form screen.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _serverError;
  Map<String, String> _fieldErrors = const {};
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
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
      appBar: AppBar(title: const Text('Create account')),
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
                  if (_serverError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _serverError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  AppTextField(
                    controller: _nameCtrl,
                    onChanged: (_) {},
                    label: 'Full name',
                    errorText: _fieldErrors['name'],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Name is required';
                      if (v.length > 100) {
                        return 'Name must be 100 characters or fewer';
                      }
                      return _fieldErrors['name'];
                    },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _emailCtrl,
                    onChanged: (_) {},
                    label: 'Email',
                    keyboardType: TextInputType.emailAddress,
                    errorText: _fieldErrors['email'],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Email is required';
                      if (!v.contains('@')) return 'Enter a valid email';
                      return _fieldErrors['email'];
                    },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _passwordCtrl,
                    onChanged: (_) {},
                    label: 'Password',
                    obscure: true,
                    errorText: _fieldErrors['password'],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password is required';
                      if (v.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return _fieldErrors['password'];
                    },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _confirmCtrl,
                    onChanged: (_) {},
                    label: 'Confirm password',
                    obscure: true,
                    validator: (v) {
                      if (v != _passwordCtrl.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Register',
                    isLoading: _isLoading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _serverError = null;
      _fieldErrors = const {};
    });
    final failure = await ref
        .read(authNotifierProvider.notifier)
        .register(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
    if (!mounted) return;
    if (failure is ValidationFailure) {
      setState(() {
        _fieldErrors = {
          for (final entry in failure.fieldErrors.entries)
            entry.key: entry.value.first,
        };
      });
      _formKey.currentState?.validate();
    } else if (failure != null) {
      setState(() => _serverError = failure.message);
    }
    setState(() => _isLoading = false);
  }
}
