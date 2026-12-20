import '../../../core/models/media_item.dart';

enum CatalogCollection {
  trending,
  popularMovies,
  popularSeries,
  topRatedMovies,
  topRatedSeries,
  upcomingMovies;

  String get label => switch (this) {
    trending => 'Trending',
    popularMovies => 'Popular Movies',
    popularSeries => 'Popular Series',
    topRatedMovies => 'Top Rated Movies',
    topRatedSeries => 'Top Rated Series',
    upcomingMovies => 'Upcoming Movies',
  };
}

class CatalogGenre {
  const CatalogGenre({required this.id, required this.name});

  final int id;
  final String name;
}

class CatalogPage {
  const CatalogPage({required this.items, required this.page, this.nextPage});

  final List<MediaItem> items;
  final int page;
  final int? nextPage;
}
