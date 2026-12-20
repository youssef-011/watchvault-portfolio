import 'package:flutter/foundation.dart';

import '../domain/appearance_repository.dart';

class AppearanceController extends ChangeNotifier {
  AppearanceController(this._repository);

  final AppearanceRepository _repository;
  // Preserve the previous app default until a preference has been saved.
  Appearance _appearance = Appearance.dark;
  bool _busy = true;
  bool _disposed = false;
  String? _message;

  Appearance get appearance => _appearance;
  bool get busy => _busy;
  String? get message => _message;

  Future<void> load() async {
    try {
      final saved = await _repository.read();
      if (!_disposed && saved != null) _appearance = saved;
    } on AppearanceStorageException {
      _message = 'Saved appearance could not be loaded.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> select(Appearance appearance) async {
    if (_busy || _disposed) return;
    if (appearance == _appearance && _message == null) return;
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      await _repository.write(appearance);
      if (!_disposed) _appearance = appearance;
    } on AppearanceStorageException {
      _message = 'Could not save your appearance. Try again.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
