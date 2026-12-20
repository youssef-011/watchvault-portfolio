import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    _subscription = _repository.sessions.listen(
      (account) {
        if (_disposed) return;
        _account = account;
        _restoring = false;
        _sessionFailed = false;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        _restoring = false;
        _sessionFailed = true;
        notifyListeners();
      },
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthAccount?> _subscription;
  AuthAccount? _account;
  bool _restoring = true;
  bool _sessionFailed = false;
  bool _busy = false;
  bool _disposed = false;

  AuthAccount? get account => _account;
  bool get restoring => _restoring;
  bool get sessionFailed => _sessionFailed;
  bool get busy => _busy;

  Future<void> register(String email, String password) =>
      _run(() => _repository.register(email.trim(), password));
  Future<void> signIn(String email, String password) =>
      _run(() => _repository.signIn(email.trim(), password));
  Future<void> signOut() => _run(_repository.signOut);
  Future<void> resetPassword(String email) =>
      _run(() => _repository.resetPassword(email.trim()));

  Future<void> updateDisplayName(String uid, String displayName) {
    final name = displayName.trim();
    if (_sessionFailed || _account?.uid != uid || name.isEmpty) {
      return Future.error(const AuthException(AuthFailure.unavailable));
    }
    return _run(() => _repository.updateDisplayName(uid, name));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || _disposed) throw const AuthException(AuthFailure.unavailable);
    _busy = true;
    notifyListeners();
    try {
      await action();
    } on AuthException {
      rethrow;
    } on Object {
      throw const AuthException(AuthFailure.unknown);
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
