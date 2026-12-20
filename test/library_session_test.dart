import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/core/models/load_status.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_key.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/features/auth/application/auth_controller.dart';
import 'package:watchvault/features/auth/domain/auth_repository.dart';
import 'package:watchvault/features/library/application/library_controller.dart';
import 'package:watchvault/features/library/application/library_session.dart';
import 'package:watchvault/features/library/data/in_memory_library_repository.dart';
import 'package:watchvault/features/library/domain/add_title_result.dart';
import 'package:watchvault/features/library/domain/library_entry.dart';
import 'package:watchvault/features/library/domain/library_item.dart';
import 'package:watchvault/features/library/domain/library_repository.dart';
import 'package:watchvault/features/library/domain/watch_status.dart';

import 'helpers/fake_auth_repository.dart';

const guestTitle = MediaItem(
  id: 1,
  title: 'Guest title',
  type: MediaType.movie,
);
const titleA = MediaItem(id: 2, title: 'A title', type: MediaType.movie);
const titleB = MediaItem(id: 2, title: 'B title', type: MediaType.series);
const accountA = AuthAccount(uid: 'a', email: 'a@example.test');
const accountB = AuthAccount(uid: 'b', email: 'b@example.test');

LibraryItem snapshot(MediaItem media) => LibraryItem(
  media: media,
  entry: LibraryEntry(
    mediaKey: media.key,
    status: WatchStatus.watched,
    userRating: 4.5,
    addedAt: DateTime.utc(2026),
  ),
);

Future<void> tick() => Future<void>.delayed(Duration.zero);

class ControlledLibrary extends InMemoryLibraryRepository {
  ControlledLibrary({super.initial});

  Completer<List<LibraryItem>>? pendingRead;
  Completer<void>? pendingWrite;
  bool denyRead = false;

  @override
  Future<List<LibraryItem>> loadItems() async {
    if (denyRead) {
      throw const LibraryStorageException(LibraryStorageFailure.denied);
    }
    return pendingRead?.future ?? super.loadItems();
  }

  @override
  Future<void> save(LibraryItem item, {bool createOnly = false}) async {
    if (pendingWrite case final pending?) await pending.future;
    await super.save(item, createOnly: createOnly);
  }

  @override
  Future<void> remove(MediaKey key) async {
    if (pendingWrite case final pending?) await pending.future;
    await super.remove(key);
  }
}

void main() {
  test(
    'session restoration selects the account without loading guest data',
    () async {
      final authRepository = FakeAuthRepository(account: accountA);
      final auth = AuthController(authRepository);
      final guest = InMemoryLibraryRepository(initial: [snapshot(guestTitle)]);
      final account = InMemoryLibraryRepository(initial: [snapshot(titleA)]);
      final library = LibrarySession(guest, auth, (_) => account);
      addTearDown(authRepository.updates.close);
      addTearDown(auth.dispose);
      addTearDown(library.dispose);
      await tick();
      expect(library.active.accountLibrary, isTrue);
      expect(library.active.items.map((item) => item.media), [titleA]);
      expect(library.active.averageRating, 4.5);
    },
  );

  test(
    'guest records survive sign-out without being copied to either account',
    () async {
      final authRepository = FakeAuthRepository();
      final auth = AuthController(authRepository);
      final guest = InMemoryLibraryRepository();
      final accounts = {
        'a': InMemoryLibraryRepository(initial: [snapshot(titleA)]),
        'b': InMemoryLibraryRepository(initial: [snapshot(titleB)]),
      };
      final library = LibrarySession(guest, auth, (uid) => accounts[uid]!);
      addTearDown(authRepository.updates.close);
      addTearDown(auth.dispose);
      addTearDown(library.dispose);
      await tick();
      await library.active.add(guestTitle);
      authRepository.updates.add(accountA);
      await tick();
      expect(library.active.items.map((item) => item.media), [titleA]);
      authRepository.updates.add(accountB);
      await tick();
      expect(library.active.items.map((item) => item.media), [titleB]);
      await auth.signOut();
      await tick();
      expect(library.active.items.map((item) => item.media), [guestTitle]);
      expect(await accounts['a']!.loadItems(), [snapshot(titleA)]);
      expect(await accounts['b']!.loadItems(), [snapshot(titleB)]);
    },
  );

  test(
    'a late read and a failed write cannot affect the new account',
    () async {
      final authRepository = FakeAuthRepository(account: accountA);
      final auth = AuthController(authRepository);
      final a = ControlledLibrary(initial: [snapshot(titleA)]);
      final b = ControlledLibrary(initial: [snapshot(titleB)])
        ..pendingRead = Completer<List<LibraryItem>>();
      final session = LibrarySession(
        InMemoryLibraryRepository(),
        auth,
        (uid) => uid == 'a' ? a : b,
      );
      addTearDown(authRepository.updates.close);
      addTearDown(auth.dispose);
      addTearDown(session.dispose);
      await tick();
      final retiredA = session.active;
      a.pendingWrite = Completer<void>();
      final write = retiredA.setRating(titleA.key, 3);
      expect(retiredA.averageRating, 3);
      authRepository.updates.add(accountB);
      await tick();
      final retiredB = session.active;
      expect(retiredA.items, isEmpty);
      expect(retiredB.items, isEmpty);
      authRepository.updates.add(null);
      await tick();
      b.pendingRead!.complete([snapshot(titleB)]);
      a.pendingWrite!.completeError(StateError('write failed'));
      await write;
      await tick();
      expect(retiredB.items, isEmpty);
      expect(session.active.items, isEmpty);
      expect(session.active.errorMessage, isNull);
      await retiredA.add(guestTitle);
      expect(retiredA.items, isEmpty);
    },
  );

  test(
    'loads server errors, retries, and rolls back a failed optimistic removal',
    () async {
      final repository = ControlledLibrary(initial: [snapshot(titleA)])
        ..denyRead = true;
      final controller = LibraryController(
        repository: repository,
        accountLibrary: true,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.loadState, LoadStatus.error);
      expect(controller.errorMessage, contains('access is unavailable'));
      expect(controller.canWrite, isFalse);
      repository.denyRead = false;
      await controller.load();
      expect(controller.loadState, LoadStatus.ready);
      repository.pendingWrite = Completer<void>();
      final remove = controller.remove(titleA.key);
      expect(controller.items, isEmpty);
      expect(controller.writing, isTrue);
      await controller.load();
      await controller.add(titleB);
      repository.pendingWrite!.completeError(StateError('write failed'));
      await remove;
      expect(controller.items, [snapshot(titleA)]);
      expect(
        controller.errorMessage,
        contains('Unable to update your library'),
      );
    },
  );

  test(
    'creates manual titles without overwriting a concurrent collision',
    () async {
      final repository = ControlledLibrary();
      final ids = [-10, -11].iterator;
      final controller = LibraryController(
        repository: repository,
        accountLibrary: true,
        manualId: () {
          ids.moveNext();
          return ids.current;
        },
      );
      addTearDown(controller.dispose);
      await controller.load();
      final original = snapshot(titleA.copyWith(id: -10));
      // Simulate a second browser creating a title after this library loaded.
      await repository.save(original, createOnly: true);
      final manual = snapshot(guestTitle);
      await controller.addTitle(
        AddTitleResult(mediaItem: manual.media, libraryEntry: manual.entry),
      );
      expect(controller.items.single.key.value, 'movie:-11');
      expect(await repository.loadItems(), [original, controller.items.single]);
      await controller.setRating(controller.items.single.key, 3.5);
      await controller.add(titleB);
      await controller.setStatus(titleB.key, WatchStatus.watching);
      await controller.load();
      expect(
        controller
            .itemFor(const MediaKey(type: MediaType.movie, id: -11))
            ?.entry
            .userRating,
        3.5,
      );
      expect(
        controller.itemFor(titleB.key)?.entry.status,
        WatchStatus.watching,
      );
      await controller.remove(titleB.key);
      expect((await repository.loadItems()).map((item) => item.key.value), [
        'movie:-10',
        'movie:-11',
      ]);
    },
  );
}
