import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../domain/media_details.dart';
import 'catalog_exception.dart';

Map<String, Object?>? objectMap(Object? value) =>
    value is Map<String, Object?> ? value : null;

Iterable<Map<String, Object?>> objectList(Object? value) =>
    value is List ? value.whereType<Map<String, Object?>>() : const [];

String? nonEmptyText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

int? positiveInt(Object? value) => value is int && value > 0 ? value : null;

MediaType? mediaType(Object? value) => switch (value) {
  'movie' => MediaType.movie,
  'tv' => MediaType.series,
  _ => null,
};

MediaItem? catalogItem(Map<String, Object?> map, MediaType? forcedType) {
  final type = forcedType ?? mediaType(map['media_type']);
  final id = positiveInt(map['id']);
  final name = nonEmptyText(
    type == MediaType.movie ? map['title'] : map['name'],
  );
  if (id == null || type == null || name == null) return null;
  final date = nonEmptyText(
    type == MediaType.movie ? map['release_date'] : map['first_air_date'],
  );
  final year = date == null ? null : DateTime.tryParse(date)?.year;
  final score = map['vote_average'];
  return MediaItem(
    id: id,
    title: name,
    type: type,
    year: year,
    posterPath: nonEmptyText(map['poster_path']),
    catalogBackdropPath: nonEmptyText(map['backdrop_path']),
    overview: nonEmptyText(map['overview']),
    voteAverage: score is num && score > 0 && score <= 10
        ? score.toDouble()
        : null,
  );
}

List<MediaItem> catalogItems(
  Object? list,
  MediaType? type, {
  MediaItem? exclude,
}) {
  final seen = {if (exclude != null) exclude.key};
  return List.unmodifiable([
    for (final row in objectList(list))
      if (catalogItem(row, type) case final item?)
        if (seen.add(item.key)) item,
  ]);
}

MediaDetails catalogDetails(Object? source, MediaType type) {
  final map = objectMap(source);
  final item = map == null ? null : catalogItem(map, type);
  if (map == null || item == null) throw const CatalogException.parse();
  final credits = objectMap(map['credits']);
  final crew = [
    ..._credits(credits?['crew'], 'job'),
    ..._credits(map['created_by'], 'job', fallback: 'Creator'),
  ];
  return MediaDetails(
    item: item,
    backdropPath: nonEmptyText(map['backdrop_path']),
    releaseDate: DateTime.tryParse(
      nonEmptyText(
            map[type == MediaType.movie ? 'release_date' : 'first_air_date'],
          ) ??
          '',
    ),
    tagline: nonEmptyText(map['tagline']),
    genres: List.unmodifiable([
      for (final row in objectList(map['genres'])) ?nonEmptyText(row['name']),
    ]),
    runtimeMinutes: type == MediaType.movie
        ? positiveInt(map['runtime'])
        : null,
    seasons: positiveInt(map['number_of_seasons']),
    episodes: positiveInt(map['number_of_episodes']),
    status: nonEmptyText(map['status']),
    originalLanguage: nonEmptyText(map['original_language']),
    voteCount: positiveInt(map['vote_count']),
    cast: _credits(credits?['cast'], 'character'),
    crew: List.unmodifiable(crew),
    officialTrailer: _trailer(objectMap(map['videos'])?['results']),
    similar: catalogItems(
      objectMap(map['similar'])?['results'],
      type,
      exclude: item,
    ),
    recommendations: catalogItems(
      objectMap(map['recommendations'])?['results'],
      type,
      exclude: item,
    ),
  );
}

List<CatalogCredit> _credits(Object? value, String field, {String? fallback}) =>
    List.unmodifiable([
      for (final row in objectList(value))
        if (nonEmptyText(row['name']) case final name?)
          if (nonEmptyText(row[field]) ?? fallback case final role?)
            CatalogCredit(
              name: name,
              role: role,
              profilePath: nonEmptyText(row['profile_path']),
            ),
    ]);

final _youtubeId = RegExp(r'^[A-Za-z0-9_-]{11}$');
final _vimeoId = RegExp(r'^[0-9]{1,12}$');

CatalogTrailer? _trailer(Object? results) {
  for (final row in objectList(results)) {
    if (row['official'] != true || row['type'] != 'Trailer') continue;
    final id = nonEmptyText(row['key']);
    if (id == null) continue;
    final name = nonEmptyText(row['name']) ?? 'Official trailer';
    if (row['site'] == 'YouTube' && _youtubeId.hasMatch(id)) {
      return CatalogTrailer(
        name: name,
        url: Uri.https('www.youtube.com', '/watch', {'v': id}),
        thumbnail: Uri.https('i.ytimg.com', '/vi/$id/hqdefault.jpg'),
      );
    }
    if (row['site'] == 'Vimeo' && _vimeoId.hasMatch(id)) {
      return CatalogTrailer(name: name, url: Uri.https('vimeo.com', '/$id'));
    }
  }
  return null;
}
