import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/app.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/core/widgets/poster_image.dart';
import 'package:watchvault/core/widgets/poster_placeholder.dart';
import 'package:watchvault/core/widgets/watch_vault_startup.dart';
import 'package:watchvault/core/widgets/media_card.dart';
import 'package:watchvault/features/catalog/data/catalog_exception.dart';
import 'package:watchvault/features/catalog/domain/catalog_discovery.dart';

import 'helpers/controllable_catalog_repository.dart';
import 'helpers/fake_auth_repository.dart';

const _capture = bool.fromEnvironment('CAPTURE_POLISH');

Future<void> _render(WidgetTester tester, Widget widget) async {
  if (_capture) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  await tester.pumpWidget(
    RepaintBoundary(key: const ValueKey('capture'), child: widget),
  );
}

Future<void> _snapshot(WidgetTester tester, String name) async {
  if (!_capture) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final path = Directory('build/test-captures');
    await path.create(recursive: true);
    await File('${path.path}/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

class _OfflineCatalog extends ControllableCatalogRepository {
  bool connected = false;

  Future<T> _check<T>(Future<T> Function() read) async {
    if (!connected) throw const CatalogException.network();
    return read();
  }

  @override
  Future<List<MediaItem>> trending() => _check(super.trending);
  @override
  Future<List<MediaItem>> popularMovies() => _check(super.popularMovies);
  @override
  Future<List<MediaItem>> popularSeries() => _check(super.popularSeries);
  @override
  Future<List<MediaItem>> topRatedMovies() => _check(super.topRatedMovies);
  @override
  Future<List<MediaItem>> topRatedSeries() => _check(super.topRatedSeries);
  @override
  Future<CatalogPage> upcomingMovies({int page = 1}) =>
      _check(() => super.upcomingMovies(page: page));
}

void main() {
  testWidgets('the first successful guest save shows the prompt once', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    addTearDown(auth.updates.close);
    await _render(
      tester,
      WatchVaultApp(
        catalog: ControllableCatalogRepository(),
        authRepository: auth,
      ),
    );
    await tester.pumpAndSettle();
    Future<void> saveFromSearch(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MediaCard).first);
      await tester.pumpAndSettle();
      final add = find.text('Add to library');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();
    await saveFromSearch('dune');
    expect(find.text('Make it yours.'), findsOneWidget);
    await _snapshot(tester, 'guest-after');
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await saveFromSearch('the bear');
    expect(find.text('Make it yours.'), findsNothing);
  });

  testWidgets('startup failure is private and retry reaches the app once', (
    tester,
  ) async {
    var calls = 0;
    final pending = Completer<void>();
    await _render(
      tester,
      WatchVaultStartup(
        initialize: () async {
          if (++calls == 1) throw StateError('internal detail');
          await pending.future;
        },
        ready: const Text('App ready', textDirection: TextDirection.ltr),
      ),
    );
    await tester.pump();
    expect(find.text('internal detail'), findsNothing);
    await _snapshot(tester, 'startup-after');
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Retry'), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('App ready'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('Home shows one offline state and recovers automatically', (
    tester,
  ) async {
    final catalog = _OfflineCatalog();
    await _render(tester, WatchVaultApp(catalog: catalog));
    await tester.pumpAndSettle();
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('No connection. Check your internet and try again.'),
      findsNothing,
    );
    expect(find.text('Go to your library'), findsOneWidget);
    await _snapshot(tester, 'offline-after');
    catalog.connected = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text("You're offline"), findsNothing);
    expect(find.text('Trending'), findsOneWidget);
  });

  testWidgets('invalid poster uses an accessible fallback with fixed bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 150,
            child: PosterImage(
              item: MediaItem(
                id: 1,
                title: 'A title',
                type: MediaType.movie,
                posterPath: 'invalid',
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(PosterPlaceholder)),
      const Size(100, 150),
    );
    expect(find.byType(Image), findsNothing);
  });
}
