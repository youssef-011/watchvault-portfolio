import 'package:watchvault/core/models/media_key.dart';

import 'library_item.dart';

abstract interface class LibraryRepository {
  Future<List<LibraryItem>> loadItems();

  Future<void> save(LibraryItem item, {bool createOnly = false});

  Future<void> remove(MediaKey key);
}

enum LibraryStorageFailure {
  accountChanged,
  collision,
  denied,
  unavailable,
  invalidData,
  unknown,
}

class LibraryStorageException implements Exception {
  const LibraryStorageException(this.failure);

  final LibraryStorageFailure failure;
}
