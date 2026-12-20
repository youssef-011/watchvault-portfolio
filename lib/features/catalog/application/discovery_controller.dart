import 'package:flutter/foundation.dart';

import '../../../core/models/load_status.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../data/catalog_exception.dart';
import '../domain/catalog_discovery.dart';
import '../domain/catalog_repository.dart';
import '../presentation/catalog_exception_message.dart';

class DiscoveryController extends ChangeNotifier {
  DiscoveryController(this.catalog, this.collection);

  final CatalogRepository catalog;
  final CatalogCollection? collection;
  MediaType type = MediaType.movie;
  List<CatalogGenre> genres = const [];
  CatalogGenre? genre;
  List<MediaItem> items = const [];
  LoadStatus status = LoadStatus.loading;
  int? nextPage;
  bool loadingMore = false;
  String? errorMessage;
  int _generation = 0;

  Future<void> loadGenres(MediaType mediaType) async {
    final generation = ++_generation;
    type = mediaType;
    genre = null;
    genres = const [];
    _reset();
    try {
      final result = await catalog.genres(mediaType);
      if (generation != _generation) return;
      genres = List.unmodifiable(result);
      status = LoadStatus.ready;
    } on Object catch (error) {
      if (generation != _generation) return;
      status = LoadStatus.error;
      errorMessage = _message(error);
    }
    notifyListeners();
  }

  Future<void> selectGenre(CatalogGenre selection) {
    genre = selection;
    return load();
  }

  Future<void> load() async {
    final generation = ++_generation;
    _reset();
    await _fetch(1, generation);
  }

  Future<void> loadMore() async {
    final page = nextPage;
    if (page == null || loadingMore) return;
    loadingMore = true;
    errorMessage = null;
    notifyListeners();
    await _fetch(page, _generation);
  }

  Future<void> _fetch(int page, int generation) async {
    try {
      final selected = collection;
      final result = selected != null
          ? await catalog.collection(selected, page: page)
          : await catalog.discover(type, genreId: genre!.id, page: page);
      if (generation != _generation) return;
      final seen = items.map((item) => item.key).toSet();
      items = List.unmodifiable([
        ...items,
        ...result.items.where((item) => seen.add(item.key)),
      ]);
      nextPage = result.nextPage;
      status = LoadStatus.ready;
    } on Object catch (error) {
      if (generation != _generation) return;
      if (page == 1) status = LoadStatus.error;
      errorMessage = _message(error);
    }
    loadingMore = false;
    notifyListeners();
  }

  void _reset() {
    items = const [];
    status = LoadStatus.loading;
    nextPage = null;
    loadingMore = false;
    errorMessage = null;
    notifyListeners();
  }

  String _message(Object error) => error is CatalogException
      ? error.userMessage
      : 'Could not load titles. Try again.';

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
