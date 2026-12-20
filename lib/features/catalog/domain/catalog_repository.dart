import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_key.dart';
import 'package:watchvault/features/catalog/domain/media_details.dart';

import '../../../core/models/media_type.dart';
import 'catalog_discovery.dart';

abstract interface class CatalogRepository {
  Future<List<MediaItem>> trending();

  Future<CatalogPage> collection(CatalogCollection collection, {int page = 1});

  Future<List<MediaItem>> popularMovies();

  Future<List<MediaItem>> popularSeries();

  Future<List<MediaItem>> topRatedMovies();

  Future<List<MediaItem>> topRatedSeries();

  Future<List<MediaItem>> search(String query);

  Future<CatalogPage> searchPage(String query, {int page = 1});

  Future<List<CatalogGenre>> genres(MediaType type);

  Future<CatalogPage> discover(
    MediaType type, {
    required int genreId,
    int page = 1,
  });

  Future<CatalogPage> upcomingMovies({int page = 1});

  Future<MediaDetails> details(MediaKey key);
}
