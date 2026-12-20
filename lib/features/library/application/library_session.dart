import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../auth/application/auth_controller.dart';
import '../domain/library_repository.dart';
import 'library_controller.dart';

/// Owns the active library. Guest storage survives sign-in within this run.
class LibrarySession extends ChangeNotifier {
  LibrarySession(this._guest, this._auth, this._accountRepository) {
    _auth?.addListener(_sync);
    _sync();
  }

  final AuthController? _auth;
  final LibraryRepository _guest;
  final LibraryRepository Function(String uid)? _accountRepository;
  LibraryController? _active;
  String? _uid;
  var _blocked = false;
  var _waiting = false;

  LibraryController get active => _active!;

  void _sync() {
    final uid = _auth?.account?.uid;
    final waiting = _auth?.restoring ?? false;
    final blocked = _auth?.sessionFailed ?? false;
    if (_active != null &&
        uid == _uid &&
        waiting == _waiting &&
        blocked == _blocked) {
      return;
    }
    _uid = uid;
    _waiting = waiting;
    _blocked = blocked;
    final repository = waiting || blocked
        ? null
        : uid == null
        ? _guest
        : _accountRepository?.call(uid);
    final old = _active;
    // Retire immediately even if widgets that reference it rebuild next frame.
    old?.dispose();
    final next = _active = LibraryController(
      repository: repository,
      accountLibrary: uid != null,
      sessionUnavailable: !waiting && repository == null,
    );
    if (repository != null) unawaited(next.load());
    notifyListeners();
  }

  @override
  void dispose() {
    _auth?.removeListener(_sync);
    _active?.dispose();
    super.dispose();
  }
}
