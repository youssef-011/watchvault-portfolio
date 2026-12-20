import 'dart:async';

import 'package:watchvault/features/auth/domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.account});

  final updates = StreamController<AuthAccount?>.broadcast();
  AuthAccount? account;
  AuthException? failure;
  Completer<void>? pending;
  String? resetEmail;

  @override
  Stream<AuthAccount?> get sessions async* {
    yield account;
    yield* updates.stream;
  }

  @override
  Future<void> register(String email, String password) =>
      signIn(email, password);

  @override
  Future<void> signIn(String email, String password) async {
    if (pending case final request?) await request.future;
    if (failure case final error?) throw error;
    account = AuthAccount(uid: 'fake-user', email: email);
    updates.add(account);
  }

  @override
  Future<void> signOut() async {
    account = null;
    updates.add(null);
  }

  @override
  Future<void> updateDisplayName(String uid, String displayName) async {
    if (pending case final request?) await request.future;
    if (failure case final error?) throw error;
    if (account?.uid != uid) {
      throw const AuthException(AuthFailure.unavailable);
    }
    account = AuthAccount(
      uid: uid,
      email: account?.email,
      displayName: displayName,
    );
    updates.add(account);
  }

  @override
  Future<void> resetPassword(String email) async {
    if (failure case final error?) throw error;
    resetEmail = email;
  }
}
