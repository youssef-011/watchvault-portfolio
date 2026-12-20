import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<AuthAccount?> get sessions => _auth.userChanges().map(
    (user) => user == null
        ? null
        : AuthAccount(
            uid: user.uid,
            email: user.email,
            displayName: user.displayName,
          ),
  );

  @override
  Future<void> register(String email, String password) => _request(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signIn(String email, String password) => _request(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signOut() => _request(_auth.signOut);

  @override
  Future<void> resetPassword(String email) => _request<void>(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      // Give the same response for known and unknown addresses.
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> updateDisplayName(String uid, String displayName) =>
      _request<void>(() async {
        final user = _auth.currentUser;
        if (user == null || user.uid != uid) {
          throw const AuthException(AuthFailure.unavailable);
        }
        await user.updateDisplayName(displayName);
      });

  Future<void> _request<T>(Future<T> Function() call) async {
    try {
      await call();
    } on FirebaseAuthException catch (error) {
      throw AuthException(switch (error.code) {
        'invalid-email' => AuthFailure.invalidEmail,
        'invalid-credential' ||
        'invalid-login-credentials' ||
        'user-not-found' ||
        'wrong-password' ||
        'user-disabled' => AuthFailure.invalidCredentials,
        'email-already-in-use' => AuthFailure.emailInUse,
        'weak-password' ||
        'password-does-not-meet-requirements' => AuthFailure.weakPassword,
        'network-request-failed' => AuthFailure.network,
        'too-many-requests' => AuthFailure.rateLimited,
        'operation-not-allowed' ||
        'app-not-authorized' => AuthFailure.unavailable,
        _ => AuthFailure.unknown,
      });
    }
  }
}
