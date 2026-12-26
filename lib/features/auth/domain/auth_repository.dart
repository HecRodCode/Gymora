import 'auth_failure.dart';
import 'auth_user.dart';

/// Signs the user in and out. Every method throws [AuthFailure] on error.
abstract interface class AuthRepository {
  /// The signed-in user, also available offline once they have signed in.
  AuthUser? get currentUser;

  Stream<AuthUser?> watchUser();

  bool get supportsGoogle;

  Future<void> signInWithGoogle();

  /// Emails a one-time code to [email].
  Future<void> sendCode(String email);

  Future<void> verifyCode({required String email, required String code});

  Future<void> signOut();
}
