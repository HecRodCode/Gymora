import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth, {required this.googleWebClientId});

  final GoTrueClient _auth;
  final String googleWebClientId;

  Future<void>? _googleInitialization;

  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  @override
  Stream<AuthUser?> watchUser() => _auth.onAuthStateChange
      // A failed background refresh is not a sign-out, so errors are ignored.
      .handleError((Object error) => debugPrint('Auth stream error: $error'))
      .map((state) => _toAuthUser(state.session?.user));

  @override
  bool get supportsGoogle => googleWebClientId.isNotEmpty;

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    final google = GoogleSignIn.instance;
    await (_googleInitialization ??= google.initialize(
      serverClientId: googleWebClientId,
    ));
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) throw AuthFailure.unknown;
    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  });

  @override
  Future<void> sendCode(String email) =>
      _guard(() => _auth.signInWithOtp(email: email));

  @override
  Future<void> verifyCode({required String email, required String code}) =>
      _guard(
        () => _auth.verifyOTP(email: email, token: code, type: OtpType.email),
      );

  @override
  Future<void> signOut() async {
    try {
      await _guard(_auth.signOut);
    } on AuthFailure catch (failure) {
      // The local session is removed first, so this also works offline.
      if (_auth.currentSession != null) rethrow;
      debugPrint('Remote sign-out failed: ${failure.name}');
    }
    if (_googleInitialization != null) await GoogleSignIn.instance.signOut();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on Exception catch (error) {
      debugPrint('Auth error: $error');
      throw toAuthFailure(error);
    }
  }

  static AuthUser? _toAuthUser(User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email ?? '');
}

@visibleForTesting
AuthFailure toAuthFailure(Exception error) => switch (error) {
  GoogleSignInException(code: GoogleSignInExceptionCode.canceled) =>
    AuthFailure.canceled,
  AuthException(statusCode: '429') => AuthFailure.tooManyRequests,
  AuthException(code: 'otp_expired') => AuthFailure.invalidCode,
  AuthException(code: 'email_address_invalid' || 'validation_failed') =>
    AuthFailure.invalidEmail,
  AuthException(
    code: 'signup_disabled' ||
        'otp_disabled' ||
        'user_banned' ||
        'email_address_not_authorized',
  ) =>
    AuthFailure.notAllowed,
  AuthRetryableFetchException(statusCode: null) => AuthFailure.offline,
  _ => AuthFailure.unknown,
};
