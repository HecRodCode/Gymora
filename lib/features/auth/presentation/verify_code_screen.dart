import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/auth_failure.dart';
import 'auth_form_page.dart';
import 'auth_providers.dart';

class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
  static const _codeLength = 6;

  /// Supabase allows one email per minute.
  static const _resendDelaySeconds = 60;

  final _codeController = TextEditingController();
  Timer? _resendTimer;
  int _secondsToResend = 0;
  bool _isBusy = false;
  AuthFailure? _failure;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsToResend = _resendDelaySeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsToResend--);
      if (_secondsToResend == 0) timer.cancel();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    try {
      await action();
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  // On success the router leaves this screen because the user is signed in.
  Future<void> _verify() => _run(() async {
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyCode(email: widget.email, code: _codeController.text);
    } on AuthFailure catch (failure) {
      if (failure == AuthFailure.invalidCode) _codeController.clear();
      rethrow;
    }
  });

  Future<void> _resend() => _run(() async {
    await ref.read(authRepositoryProvider).sendCode(widget.email);
    if (mounted) setState(_startResendTimer);
  });

  @override
  Widget build(BuildContext context) {
    final canResend = !_isBusy && _secondsToResend == 0;

    return AuthFormPage(
      title: 'Revisa tu correo',
      message: 'Enviamos un código de 6 dígitos a ${widget.email}.',
      errorMessage: _failure?.message,
      showBackButton: true,
      children: [
        TextField(
          controller: _codeController,
          readOnly: _isBusy,
          autofocus: true,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_codeLength),
          ],
          style: Theme.of(context).textTheme.headlineLarge
              ?.copyWith(letterSpacing: 8),
          decoration: const InputDecoration(labelText: 'Código'),
          onChanged: (code) {
            if (code.length == _codeLength) _verify();
          },
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: canResend ? _resend : null,
          child: Text(
            _secondsToResend == 0
                ? 'Reenviar código'
                : 'Reenviar código en $_secondsToResend s',
          ),
        ),
      ],
    );
  }
}
