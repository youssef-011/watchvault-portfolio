import '../../../core/models/media_item.dart';

class MediaDetails {
  const MediaDetails({
    required this.item,
    this.tagline,
    this.backdropPath,
    this.releaseDate,
    this.genres = const [],
    this.runtimeMinutes,
    this.seasons,
    this.episodes,
    this.status,
    this.originalLanguage,
    this.voteCount,
    this.cast = const [],
    this.crew = const [],
    this.officialTrailer,
    this.similar = const [],
    this.recommendations = const [],
  });

  final MediaItem item;
  final String? tagline;
  final String? backdropPath;
  final DateTime? releaseDate;
  final List<String> genres;
  final int? runtimeMinutes;
  final int? seasons;
  final int? episodes;
  final String? status;
  final String? originalLanguage;
  final int? voteCount;
  final List<CatalogCredit> cast;
  final List<CatalogCredit> crew;
  final CatalogTrailer? officialTrailer;
  final List<MediaItem> similar;
  final List<MediaItem> recommendations;

  Iterable<CatalogCredit> get directors =>
      crew.where((credit) => credit.role == 'Director');
}

class CatalogCredit {
  const CatalogCredit({
    required this.name,
    required this.role,
    this.profilePath,
  });

  final String name;
  final String role;
  final String? profilePath;
}

class CatalogTrailer {
  const CatalogTrailer({required this.name, required this.url, this.thumbnail});

  final String name;
  final Uri url;
  final Uri? thumbnail;
}
