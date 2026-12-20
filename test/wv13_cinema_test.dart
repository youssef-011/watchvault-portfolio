import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/core/widgets/cinematic_title.dart';
import 'package:watchvault/features/catalog/application/discovery_controller.dart';
import 'package:watchvault/features/catalog/domain/catalog_discovery.dart';
import 'package:watchvault/features/search/application/search_results_controller.dart';

import 'helpers/fake_catalog_repository.dart';
import 'helpers/mock_media.dart';

class _PagedCatalog extends FakeCatalogRepository {
  final olderSearch = Completer<CatalogPage>();
  final olderGenre = Completer<CatalogPage>();

  @override
  Future<CatalogPage> searchPage(String query, {int page = 1}) async {
    if (page == 2) return olderSearch.future;
    return CatalogPage(
      items: [query == 'older' ? mockMedia[0] : mockMedia[1]],
      page: 1,
      nextPage: query == 'older' ? 2 : null,
    );
  }

  @override
  Future<List<CatalogGenre>> genres(MediaType type) async => const [
    CatalogGenre(id: 1, name: 'Drama'),
  ];

  @override
  Future<CatalogPage> discover(
    MediaType type, {
    required int genreId,
    int page = 1,
  }) async {
    if (type == MediaType.movie) return olderGenre.future;
    return CatalogPage(items: [mockMedia[4]], page: page);
  }
}

void main() {
  test('query changes discard late page results', () async {
    final catalog = _PagedCatalog();
    final controller = SearchResultsController(catalog: catalog);
    addTearDown(controller.dispose);
    controller.setQuery('older');
    await controller.retry();
    final load = controller.loadMore();
    controller.setQuery('current');
    await controller.retry();
    catalog.olderSearch.complete(CatalogPage(items: [mockMedia[0]], page: 2));
    await load;
    expect(controller.results, [mockMedia[1]]);
    expect(controller.loadingMore, isFalse);
  });

  test('changing genre type discards stale discovery results', () async {
    final catalog = _PagedCatalog();
    final controller = DiscoveryController(catalog, null);
    addTearDown(controller.dispose);
    await controller.loadGenres(MediaType.movie);
    final old = controller.selectGenre(controller.genres.single);
    await controller.loadGenres(MediaType.series);
    await controller.selectGenre(controller.genres.single);
    catalog.olderGenre.complete(CatalogPage(items: [mockMedia[0]], page: 1));
    await old;
    expect(controller.items, [mockMedia[4]]);
  });

  testWidgets('wide enough numbered title keeps its last two words together', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          child: SizedBox(
            width: 670,
            child: CinematicTitle('John Wick: Chapter 4'),
          ),
        ),
      ),
    );
    expect(find.text('John Wick: Chapter\u00a04'), findsOneWidget);
  });

  testWidgets('guest can open genre discovery and view real route contents', (
    tester,
  ) async {
    await tester.pumpWidget(WatchVaultApp(catalog: _PagedCatalog()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse genres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Series').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drama'));
    await tester.pumpAndSettle();
    expect(find.text(mockMedia[4].title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
