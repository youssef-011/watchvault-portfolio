import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:watchvault/core/models/load_status.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_key.dart';
import 'package:watchvault/core/models/media_type.dart';

import '../domain/add_title_result.dart';
import '../domain/library_entry.dart';
import '../domain/library_item.dart';
import '../domain/library_repository.dart';
import '../domain/watch_status.dart';

class LibraryController extends ChangeNotifier {
  LibraryController({
    required this.repository,
    this.accountLibrary = false,
    bool sessionUnavailable = false,
    int Function()? manualId,
  }) : _manualId = manualId ?? _randomManualId {
    if (sessionUnavailable) {
      _loadState = LoadStatus.error;
      _errorMessage = 'Unable to connect to your library. Check your account and try again.';
    }
    _itemsView = UnmodifiableListView(_items);
  }

  final LibraryRepository? repository;
  final bool accountLibrary;
  final int Function() _manualId;
  bool _disposed = false;
  bool _writing = false;
  bool _loading = false;

  bool get disposed => _disposed;
  bool get canWrite =>
      !_disposed && !_writing && _loadState == LoadStatus.ready;
  bool get canRetry => repository != null && !_disposed;
  bool get writing => _writing;
  int successfulAdditions = 0;

  static int _randomManualId() {
    // Stay in JavaScript's safe integer range and away from catalog IDs.
    final random = Random.secure();
    return -(random.nextInt(1 << 26) * (1 << 26) + random.nextInt(1 << 26) + 1);
  }

  final List<LibraryItem> _items = [];
  late final List<LibraryItem> _itemsView;
  final Map<MediaType, int> _nextNegativeId = {
    MediaType.movie: -1,
    MediaType.series: -1,
  };
  final Map<MediaKey, MediaKey> _manualSnapshotKeys = {};
  LoadStatus _loadState = LoadStatus.loading;
  String? _errorMessage;

  List<LibraryItem> get items => _itemsView;
  LoadStatus get loadState => _loadState;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    final source = repository;
    if (_disposed || _writing || source == null || _loading) return;
    _loading = true;
    _loadState = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await source.loadItems();
      if (_disposed) return;
      _items
        ..clear()
        ..addAll(loaded);
      _loadState = LoadStatus.ready;
      _errorMessage = null;
    } on Object catch (error) {
      if (_disposed) return;
      _loadState = LoadStatus.error;
      _errorMessage =
          error is LibraryStorageException &&
              error.failure == LibraryStorageFailure.denied
          ? 'Unable to load your library. Account storage access is unavailable.'
          : 'Unable to load your library. Please try again.';
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  LibraryItem? itemFor(MediaKey key) {
    for (final item in _items) {
      if (item.key == key) return item;
    }
    return null;
  }

  bool isInLibrary(MediaKey key) => itemFor(key) != null;

  LibraryEntry? entryFor(MediaKey key) => itemFor(key)?.entry;

  List<LibraryItem> itemsByStatus(WatchStatus status) =>
      List<LibraryItem>.unmodifiable(
        _items.where((item) => item.entry.status == status),
      );

  int countFor(WatchStatus status) =>
      _items.where((item) => item.entry.status == status).length;

  double? get averageRating {
    var total = 0.0;
    var count = 0;
    for (final item in _items) {
      final entry = item.entry;
      if (entry.status == WatchStatus.watched && entry.userRating != null) {
        total += entry.userRating!;
        count++;
      }
    }
    return count == 0 ? null : total / count;
  }

  Future<void> add(
    MediaItem media, {
    WatchStatus status = WatchStatus.wantToWatch,
  }) async {
    if (!canWrite || isInLibrary(media.key)) return;
    final entry = LibraryEntry(
      mediaKey: media.key,
      status: status,
      addedAt: DateTime.now(),
    );
    await _saveOptimistically(LibraryItem(media: media, entry: entry));
  }

  Future<void> addTitle(AddTitleResult result) async {
    if (!canWrite) return;
    if (accountLibrary) {
      await _write(() async {
        // A server-side create-only transaction also covers other browsers.
        for (var attempt = 0; attempt < 3; attempt++) {
          if (_disposed) return;
          final item = _manualItem(result, _manualId());
          if (isInLibrary(item.key)) continue;
          _items.add(item);
          notifyListeners();
          try {
            await repository!.save(item, createOnly: true);
            return;
          } on LibraryStorageException catch (error) {
            if (_disposed) return;
            _items.remove(item);
            if (error.failure != LibraryStorageFailure.collision) rethrow;
          } on Object {
            if (!_disposed) _items.remove(item);
            rethrow;
          }
        }
        throw const LibraryStorageException(LibraryStorageFailure.collision);
      });
      return;
    }

    final media = result.mediaItem;
    final previousSnapshotKey = _manualSnapshotKeys[media.key];
    if (previousSnapshotKey != null && isInLibrary(previousSnapshotKey)) return;
    var id = _nextNegativeId[media.type]!;
    while (isInLibrary(MediaKey(type: media.type, id: id))) {
      id--;
    }
    _nextNegativeId[media.type] = id - 1;
    final item = _manualItem(result, id);
    _manualSnapshotKeys[media.key] = item.key;
    await _saveOptimistically(item);
  }

  LibraryItem _manualItem(AddTitleResult result, int id) {
    final snapshot = result.mediaItem.copyWith(id: id);
    final entry = result.libraryEntry;
    return LibraryItem(
      media: snapshot,
      entry: LibraryEntry(
        mediaKey: snapshot.key,
        status: entry.status,
        userRating: entry.status == WatchStatus.watched
            ? entry.userRating
            : null,
        addedAt: entry.addedAt,
      ),
    );
  }

  Future<void> setStatus(MediaKey key, WatchStatus status) async {
    final current = itemFor(key);
    if (!canWrite || current == null) return;
    final entry = LibraryEntry(
      mediaKey: current.key,
      status: status,
      userRating: status == WatchStatus.watched
          ? current.entry.userRating
          : null,
      addedAt: current.entry.addedAt,
    );
    await _replaceOptimistically(current, current.copyWith(entry: entry));
  }

  Future<void> setRating(MediaKey key, double? rating) async {
    if (rating != null &&
        (!rating.isFinite ||
            rating < 0.5 ||
            rating > 5.0 ||
            rating * 2 != (rating * 2).round())) {
      throw ArgumentError.value(
        rating,
        'rating',
        'Must be null or a half-step from 0.5 to 5.0.',
      );
    }
    final current = itemFor(key);
    if (!canWrite ||
        current == null ||
        current.entry.status != WatchStatus.watched) {
      return;
    }
    final entry = LibraryEntry(
      mediaKey: current.key,
      status: current.entry.status,
      userRating: rating,
      addedAt: current.entry.addedAt,
    );
    await _replaceOptimistically(current, current.copyWith(entry: entry));
  }

  Future<void> remove(MediaKey key) async {
    if (!canWrite) return;
    final index = _items.indexWhere((item) => item.key == key);
    if (index < 0) return;
    final item = _items[index];
    await _mutate(
      apply: () => _items.removeAt(index),
      persist: () => repository!.remove(key),
      undo: () => _items.insert(index, item),
    );
  }

  Future<void> _saveOptimistically(LibraryItem item) => _mutate(
    apply: () => _items.add(item),
    persist: () async {
      await repository!.save(item, createOnly: accountLibrary);
      if (!_disposed) successfulAdditions++;
    },
    undo: () => _items.remove(item),
  );

  Future<void> _replaceOptimistically(
    LibraryItem oldItem,
    LibraryItem newItem,
  ) {
    final index = _items.indexOf(oldItem);
    if (index < 0) return Future.value();
    return _mutate(
      apply: () => _items[index] = newItem,
      persist: () => repository!.save(newItem),
      undo: () => _items[index] = oldItem,
    );
  }

  Future<void> _mutate({
    required VoidCallback apply,
    required Future<void> Function() persist,
    required VoidCallback undo,
  }) => _write(() async {
    apply();
    notifyListeners();
    try {
      await persist();
    } on Object {
      if (!_disposed) undo();
      rethrow;
    }
  });

  Future<void> _write(Future<void> Function() action) async {
    if (!canWrite) return;
    _writing = true;
    _errorMessage = null;
    try {
      await action();
    } on Object {
      if (!_disposed) {
        _errorMessage = 'Unable to update your library. Please try again.';
      }
    } finally {
      _writing = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _items.clear();
    _manualSnapshotKeys.clear();
    super.dispose();
  }
}
