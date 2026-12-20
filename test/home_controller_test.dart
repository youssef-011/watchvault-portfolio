import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/core/models/load_status.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/features/home/application/home_controller.dart';

import 'helpers/controllable_catalog_repository.dart';

class _OverlappingCatalog extends ControllableCatalogRepository {
  final calls = <Completer<List<MediaItem>>>[];

  @override
  Future<List<MediaItem>> trending() {
    final request = Completer<List<MediaItem>>();
    calls.add(request);
    return request.future;
  }
}

void main() {
  test(
    'a late Home response cannot overwrite newer data or notify after dispose',
    () async {
      final repo = _OverlappingCatalog();
      final controller = HomeController(catalog: repo);
      final first = controller.loadSection(HomeSection.trending);
      final second = controller.loadSection(HomeSection.trending);
      const latest = MediaItem(id: 1, title: 'Latest', type: MediaType.movie);
      repo.calls[1].complete([latest]);
      await second;
      repo.calls[0].complete([]);
      await first;
      expect(controller.section(HomeSection.trending).items, [latest]);
      final pending = controller.loadSection(HomeSection.trending);
      controller.dispose();
      repo.calls[2].complete([]);
      await pending;
    },
  );

  test(
    'home sections load independently and a failed section can retry',
    () async {
      final repository = ControllableCatalogRepository()
        ..failures.add('trending');
      final controller = HomeController(catalog: repository);
      addTearDown(controller.dispose);

      await controller.loadAll();

      expect(controller.section(HomeSection.trending).status, LoadStatus.error);
      expect(
        controller.section(HomeSection.popularMovies).status,
        LoadStatus.ready,
      );
      repository.failures.remove('trending');
      await controller.loadSection(HomeSection.trending);
      expect(controller.section(HomeSection.trending).status, LoadStatus.ready);
    },
  );
}
