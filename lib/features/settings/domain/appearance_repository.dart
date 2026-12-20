enum Appearance { system, dark, light }

abstract interface class AppearanceRepository {
  Future<Appearance?> read();
  Future<void> write(Appearance appearance);
}

class AppearanceStorageException implements Exception {
  const AppearanceStorageException();
}
