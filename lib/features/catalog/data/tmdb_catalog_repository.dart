import '../../../core/models/media_item.dart';
import '../../../core/models/media_key.dart';
import '../../../core/models/media_type.dart';
import '../domain/catalog_discovery.dart';
import '../domain/catalog_repository.dart';
import '../domain/media_details.dart';
import 'catalog_exception.dart';
import 'tmdb_client.dart';
import 'tmdb_mappers.dart';

class TmdbCatalogRepository implements CatalogRepository {
  const TmdbCatalogRepository({required this.client});

  final TmdbClient client;
  static const _maxPage = 500;

  @override
  Future<List<MediaItem>> trending() => _results('/trending/all/week');

  @override
  Future<CatalogPage> collection(
    CatalogCollection collection, {
    int page = 1,
  }) => switch (collection) {
    CatalogCollection.trending => _page('/trending/all/week', page),
    CatalogCollection.popularMovies => _page(
      '/movie/popular',
      page,
      type: MediaType.movie,
    ),
    CatalogCollection.popularSeries => _page(
      '/tv/popular',
      page,
      type: MediaType.series,
    ),
    CatalogCollection.topRatedMovies => _page(
      '/movie/top_rated',
      page,
      type: MediaType.movie,
    ),
    CatalogCollection.topRatedSeries => _page(
      '/tv/top_rated',
      page,
      type: MediaType.series,
    ),
    CatalogCollection.upcomingMovies => upcomingMovies(page: page),
  };

  @override
  Future<List<MediaItem>> popularMovies() =>
      _results('/movie/popular', type: MediaType.movie);

  @override
  Future<List<MediaItem>> popularSeries() =>
      _results('/tv/popular', type: MediaType.series);

  @override
  Future<List<MediaItem>> topRatedMovies() =>
      _results('/movie/top_rated', type: MediaType.movie);

  @override
  Future<List<MediaItem>> topRatedSeries() =>
      _results('/tv/top_rated', type: MediaType.series);

  @override
  Future<List<MediaItem>> search(String query) async =>
      (await searchPage(query)).items;

  @override
  Future<CatalogPage> searchPage(String query, {int page = 1}) => _page(
    '/search/multi',
    page,
    query: {'query': query, 'include_adult': 'false'},
  );

  @override
  Future<List<CatalogGenre>> genres(MediaType type) async {
    final response = objectMap(
      await client.getJson('/genre/${_kind(type)}/list'),
    );
    final value = response?['genres'];
    if (value is! List) throw const CatalogException.parse();
    return List.unmodifiable([
      for (final row in objectList(value))
        if (positiveInt(row['id']) case final id?)
          if (nonEmptyText(row['name']) case final name?)
            CatalogGenre(id: id, name: name),
    ]);
  }

  @override
  Future<CatalogPage> discover(
    MediaType type, {
    required int genreId,
    int page = 1,
  }) {
    if (genreId <= 0) throw ArgumentError.value(genreId, 'genreId');
    return _page(
      '/discover/${_kind(type)}',
      page,
      type: type,
      query: {
        'with_genres': '$genreId',
        'include_adult': 'false',
        'sort_by': 'popularity.desc',
      },
    );
  }

  @override
  Future<CatalogPage> upcomingMovies({int page = 1}) =>
      _page('/movie/upcoming', page, type: MediaType.movie);

  @override
  Future<MediaDetails> details(MediaKey key) async {
    final response = await client.getJson(
      '/${_kind(key.type)}/${key.id}',
      queryParameters: {
        'append_to_response': 'credits,videos,similar,recommendations',
      },
      reuseFor: const Duration(minutes: 2),
    );
    final result = catalogDetails(response, key.type);
    if (result.item.key != key) throw const CatalogException.parse();
    return result;
  }

  Future<List<MediaItem>> _results(String endpoint, {MediaType? type}) async =>
      (await _page(endpoint, 1, type: type)).items;

  Future<CatalogPage> _page(
    String endpoint,
    int page, {
    MediaType? type,
    Map<String, String> query = const {},
  }) async {
    RangeError.checkValueInInterval(page, 1, _maxPage, 'page');
    final response = objectMap(
      await client.getJson(
        endpoint,
        queryParameters: {...query, if (page > 1) 'page': '$page'},
      ),
    );
    final results = response?['results'];
    if (results is! List) throw const CatalogException.parse();
    final total = positiveInt(response?['total_pages']) ?? page;
    return CatalogPage(
      items: catalogItems(results, type),
      page: page,
      nextPage: page < total && page < _maxPage ? page + 1 : null,
    );
  }

  String _kind(MediaType type) => type == MediaType.movie ? 'movie' : 'tv';
}
