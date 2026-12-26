import 'dart:async';

import 'package:gymora/features/auth/domain/auth_failure.dart';
import 'package:gymora/features/auth/domain/auth_repository.dart';
import 'package:gymora/features/auth/domain/auth_user.dart';

const testUser = AuthUser(id: 'user-1', email: 'ana@example.com');

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser, this.supportsGoogle = true});

  static const validCode = '123456';

  final _changes = StreamController<AuthUser?>.broadcast();
  final sentCodes = <String>[];

  /// When set, the next call throws it.
  AuthFailure? nextFailure;

  @override
  AuthUser? currentUser;

  @override
  bool supportsGoogle;

  void _setUser(AuthUser? user) {
    currentUser = user;
    _changes.add(user);
  }

  void _throwIfNeeded() {
    final failure = nextFailure;
    nextFailure = null;
    if (failure != null) throw failure;
  }

  @override
  Stream<AuthUser?> watchUser() => _changes.stream;

  @override
  Future<void> signInWithGoogle() async {
    _throwIfNeeded();
    _setUser(testUser);
  }

  @override
  Future<void> sendCode(String email) async {
    _throwIfNeeded();
    sentCodes.add(email);
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    _throwIfNeeded();
    if (code != validCode) throw AuthFailure.invalidCode;
    _setUser(AuthUser(id: 'user-1', email: email));
  }

  @override
  Future<void> signOut() async => _setUser(null);
}
