import '../domain/appearance_repository.dart';
import 'appearance_store_native.dart'
    if (dart.library.js_interop) 'appearance_store_web.dart'
    as store;

class LocalAppearanceRepository implements AppearanceRepository {
  const LocalAppearanceRepository();

  @override
  Future<Appearance?> read() async {
    try {
      final value = await store.readAppearance();
      return Appearance.values.asNameMap()[value];
    } on Object {
      throw const AppearanceStorageException();
    }
  }

  @override
  Future<void> write(Appearance appearance) async {
    try {
      await store.writeAppearance(appearance.name);
    } on Object {
      throw const AppearanceStorageException();
    }
  }
}
