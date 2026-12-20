import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/media_key.dart';
import '../domain/library_item.dart';
import '../domain/library_repository.dart';
import 'firestore_library_codec.dart';

class FirestoreLibraryRepository implements LibraryRepository {
  FirestoreLibraryRepository(
    FirebaseFirestore firestore, {
    required String uid,
    required this.currentUid,
  }) : _uid = uid,
       _library = firestore.collection('users').doc(uid).collection('library'),
       _firestore = firestore;

  final FirebaseFirestore _firestore;
  final String _uid;
  final String? Function() currentUid;
  final CollectionReference<Map<String, dynamic>> _library;

  @override
  Future<List<LibraryItem>> loadItems() => _forAccount(() async {
    final snapshot = await _library.get(
      const GetOptions(source: Source.server),
    );
    return [
      for (final doc in snapshot.docs)
        FirestoreLibraryCodec.decode(doc.id, doc.data()),
    ];
  });

  @override
  Future<void> save(LibraryItem item, {bool createOnly = false}) =>
      _forAccount(() async {
        final ref = _library.doc(FirestoreLibraryCodec.documentId(item.key));
        final data = FirestoreLibraryCodec.encode(item);
        if (createOnly) {
          await _firestore.runTransaction((transaction) async {
            _checkAccount();
            final existing = await transaction.get(ref);
            _checkAccount();
            if (existing.exists) {
              throw const LibraryStorageException(
                LibraryStorageFailure.collision,
              );
            }
            transaction.set(ref, data);
          });
        } else {
          await ref.set(data);
        }
      });

  @override
  Future<void> remove(MediaKey key) => _forAccount(
    () => _library.doc(FirestoreLibraryCodec.documentId(key)).delete(),
  );

  void _checkAccount() {
    if (currentUid() != _uid) {
      throw const LibraryStorageException(LibraryStorageFailure.accountChanged);
    }
  }

  Future<T> _forAccount<T>(Future<T> Function() action) async {
    _checkAccount();
    try {
      final result = await action();
      _checkAccount();
      return result;
    } on FirebaseException catch (error) {
      throw LibraryStorageException(switch (error.code) {
        'permission-denied' ||
        'unauthenticated' => LibraryStorageFailure.denied,
        'unavailable' ||
        'deadline-exceeded' => LibraryStorageFailure.unavailable,
        _ => LibraryStorageFailure.unknown,
      });
    } on FormatException {
      throw const LibraryStorageException(LibraryStorageFailure.invalidData);
    } on TypeError {
      throw const LibraryStorageException(LibraryStorageFailure.invalidData);
    } on ArgumentError {
      throw const LibraryStorageException(LibraryStorageFailure.invalidData);
    } on AssertionError {
      throw const LibraryStorageException(LibraryStorageFailure.invalidData);
    }
  }
}
