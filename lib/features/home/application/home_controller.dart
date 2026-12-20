import 'package:flutter/foundation.dart';
import 'package:watchvault/core/models/load_status.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/features/catalog/data/catalog_exception.dart';
import 'package:watchvault/features/catalog/domain/catalog_repository.dart';
import 'package:watchvault/features/catalog/presentation/catalog_exception_message.dart';

enum HomeSection {
  trending,
  popularMovies,
  popularSeries,
  topRatedMovies,
  topRatedSeries,
  upcomingMovies,
}

class HomeSectionState {
  const HomeSectionState({
    this.status = LoadStatus.loading,
    this.items = const [],
    this.errorMessage,
    this.failure,
  });

  final LoadStatus status;
  final List<MediaItem> items;
  final String? errorMessage;
  final CatalogFailure? failure;
}

class HomeController extends ChangeNotifier {
  HomeController({required this.catalog}) {
    _sections = {
      for (final section in HomeSection.values)
        section: const HomeSectionState(),
    };
  }

  final CatalogRepository catalog;
  late final Map<HomeSection, HomeSectionState> _sections;
  bool _hasLoaded = false;
  bool _disposed = false;
  final _requests = <HomeSection, int>{};
  bool _recovering = false;

  bool get offline => _sections.values.every(
    (state) => state.failure == CatalogFailure.network,
  );

  bool get hasContent =>
      _sections.values.any((state) => state.items.isNotEmpty);

  Future<void> recover() async {
    if (_recovering || !offline || _disposed) return;
    _recovering = true;
    try {
      await loadSection(HomeSection.trending, preserveState: true);
      if (!offline &&
          section(HomeSection.trending).status == LoadStatus.ready) {
        await Future.wait(
          HomeSection.values
              .where((section) => section != HomeSection.trending)
              .map((section) => loadSection(section, preserveState: true)),
        );
      }
    } finally {
      _recovering = false;
      if (!_disposed) notifyListeners();
    }
  }

  HomeSectionState section(HomeSection section) => _sections[section]!;

  Future<void> loadAll() async {
    _hasLoaded = true;
    await Future.wait(HomeSection.values.map(loadSection));
  }

  Future<void> loadIfNeeded() async {
    if (!_hasLoaded) await loadAll();
  }

  Future<void> loadSection(
    HomeSection section, {
    bool preserveState = false,
  }) async {
    if (_disposed) return;
    final request = (_requests[section] ?? 0) + 1;
    _requests[section] = request;
    final previous = _sections[section]!;
    if (!preserveState && previous.items.isEmpty) {
      _sections[section] = const HomeSectionState(status: LoadStatus.loading);
      notifyListeners();
    }
    try {
      final items = await switch (section) {
        HomeSection.trending => catalog.trending(),
        HomeSection.popularMovies => catalog.popularMovies(),
        HomeSection.popularSeries => catalog.popularSeries(),
        HomeSection.topRatedMovies => catalog.topRatedMovies(),
        HomeSection.topRatedSeries => catalog.topRatedSeries(),
        HomeSection.upcomingMovies => catalog.upcomingMovies().then(
          (page) => page.items,
        ),
      };
      if (_disposed || _requests[section] != request) return;
      _sections[section] = HomeSectionState(
        status: LoadStatus.ready,
        items: List<MediaItem>.unmodifiable(items),
      );
    } on Object catch (error) {
      if (_disposed || _requests[section] != request) return;
      _sections[section] = HomeSectionState(
        status: LoadStatus.error,
        items: previous.items,
        failure: error is CatalogException ? error.failure : null,
        errorMessage: error is CatalogException
            ? error.userMessage
            : 'Something went wrong. Try again.',
      );
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
