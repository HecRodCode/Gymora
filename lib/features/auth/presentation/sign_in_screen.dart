import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../domain/auth_failure.dart';
import 'auth_form_page.dart';
import 'auth_providers.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _emailController = TextEditingController();
  bool _isBusy = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    try {
      await action();
    } on AuthFailure catch (failure) {
      // Closing the Google dialog is a choice, not an error to report.
      if (mounted && failure != AuthFailure.canceled) {
        setState(() => _failure = failure);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim().toLowerCase();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _failure = AuthFailure.invalidEmail);
      return;
    }
    await _run(() async {
      await ref.read(authRepositoryProvider).sendCode(email);
      if (mounted) await context.push(AppRoutes.verifyCodeFor(email));
    });
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(authRepositoryProvider);

    return AuthFormPage(
      title: 'Gymora',
      message: 'Registra tu entrenamiento y tu progreso.',
      errorMessage: _failure?.message,
      showLogo: true,
      children: [
        if (repository.supportsGoogle) ...[
          OutlinedButton.icon(
            onPressed: _isBusy ? null : () => _run(repository.signInWithGoogle),
            icon: Image.asset('assets/images/google_logo.png', height: 20),
            label: const Text('Continuar con Google'),
          ),
          const SizedBox(height: 20),
          const _OrDivider(),
          const SizedBox(height: 20),
        ],
        TextField(
          controller: _emailController,
          enabled: !_isBusy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Tu correo'),
          onSubmitted: (_) => _sendCode(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isBusy ? null : _sendCode,
          child: const Text('Enviarme un código'),
        ),
      ],
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'o',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
