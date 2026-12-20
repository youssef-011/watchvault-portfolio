import 'package:flutter_test/flutter_test.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/core/models/media_type.dart';
import 'package:watchvault/features/library/data/firestore_library_codec.dart';
import 'package:watchvault/features/library/domain/library_entry.dart';
import 'package:watchvault/features/library/domain/library_item.dart';
import 'package:watchvault/features/library/domain/watch_status.dart';

void main() {
  LibraryItem item(MediaType type, int id) {
    final media = MediaItem(
      id: id,
      title: 'Example title',
      type: type,
      posterPath: '/example.jpg',
      overview: 'Example overview',
      year: 2026,
      voteAverage: 8,
    );
    return LibraryItem(
      media: media,
      entry: LibraryEntry(
        mediaKey: media.key,
        status: WatchStatus.watched,
        userRating: 4.5,
        addedAt: DateTime.utc(2026, 1, 1),
      ),
    );
  }

  test('round trips catalog movies, series, and persistent manual IDs', () {
    final entries = [
      item(MediaType.movie, 9),
      item(MediaType.series, 9),
      item(MediaType.series, -4503599627370496),
    ];
    final ids = entries.map(
      (item) => FirestoreLibraryCodec.documentId(item.key),
    );
    expect(ids, ['movie:9', 'series:9', 'series:-4503599627370496']);
    for (final item in entries) {
      final data = FirestoreLibraryCodec.encode(item);
      final entry = data['entry']! as Map;
      expect(entry['addedAt'], '2026-01-01T00:00:00.000Z');
      final restored = FirestoreLibraryCodec.decode(item.key.value, data);
      expect(restored.key, item.key);
      expect(restored.entry, item.entry);
      if (item.media.id < 0) {
        expect(restored.media, item.media);
      } else {
        expect(restored.media.title, 'Saved ${item.media.type.name} #9');
        expect(restored.media.posterPath, isNull);
        expect(restored.media.overview, isNull);
        expect(restored.media.year, isNull);
        expect(restored.media.voteAverage, isNull);
      }
    }
  });

  test('legacy snapshots decode as references even without a network', () {
    final legacy = item(MediaType.movie, 9);
    final restored = FirestoreLibraryCodec.decode('movie:9', legacy.toMap());
    expect(restored.entry, legacy.entry);
    expect(restored.media.title, 'Saved movie #9');
    expect(restored.media.posterPath, isNull);
    expect(restored.media.overview, isNull);
    expect(
      FirestoreLibraryCodec.encode(restored),
      FirestoreLibraryCodec.encode(legacy),
    );
  });

  test('rejects a document with a mismatched key or a rating on Watching', () {
    final title = item(MediaType.movie, 9);
    final data = FirestoreLibraryCodec.encode(title);
    expect(
      () => FirestoreLibraryCodec.decode('series:9', data),
      throwsFormatException,
    );
    (data['entry']! as Map)['status'] = 'watching';
    expect(
      () => FirestoreLibraryCodec.decode('movie:9', data),
      throwsFormatException,
    );
  });
}
