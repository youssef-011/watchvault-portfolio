class AuthAccount {
  const AuthAccount({required this.uid, required this.email, this.displayName});

  final String uid;
  final String? email;
  final String? displayName;
}

enum AuthFailure {
  invalidEmail,
  invalidCredentials,
  emailInUse,
  weakPassword,
  network,
  rateLimited,
  unavailable,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);

  final AuthFailure failure;
}

abstract interface class AuthRepository {
  Stream<AuthAccount?> get sessions;

  Future<void> register(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> updateDisplayName(String uid, String displayName);
}
