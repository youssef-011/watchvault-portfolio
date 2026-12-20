import 'dart:js_interop';

@JS('localStorage')
external _Storage get _storage;

extension type _Storage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

const _key = 'watchvault.appearance';

Future<String?> readAppearance() async => _storage.getItem(_key);
Future<void> writeAppearance(String value) async =>
    _storage.setItem(_key, value);
