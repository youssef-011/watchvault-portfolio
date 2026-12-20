import '../../../core/models/media_item.dart';
import '../../../core/models/media_key.dart';
import '../../../core/models/media_type.dart';
import '../domain/library_item.dart';
import '../domain/watch_status.dart';

abstract final class FirestoreLibraryCodec {
  static String documentId(MediaKey key) => key.value;

  static Map<String, Object?> encode(LibraryItem item) {
    _validate(item.key.value, item);
    final data = item.copyWith(media: _storedMedia(item.media)).toMap();
    data['entry'] = {
      ...item.entry.toMap(),
      'addedAt': item.entry.addedAt.toUtc().toIso8601String(),
    };
    return data;
  }

  static LibraryItem decode(String id, Map<String, Object?> data) {
    final item = LibraryItem.fromMap(data);
    _validate(id, item);
    return item.copyWith(media: _storedMedia(item.media));
  }

  static MediaItem _storedMedia(MediaItem media) => media.id < 0
      ? media
      : MediaItem(
          id: media.id,
          type: media.type,
          title:
              'Saved ${media.type == MediaType.movie ? 'movie' : 'series'} #${media.id}',
        );

  static void _validate(String id, LibraryItem item) {
    final rating = item.entry.userRating;
    if (id != documentId(item.key) ||
        item.entry.mediaKey != item.key ||
        item.media.title.trim().isEmpty ||
        (rating != null &&
            (item.entry.status != WatchStatus.watched ||
                !rating.isFinite ||
                rating < 0.5 ||
                rating > 5 ||
                (rating * 2) % 1 != 0))) {
      throw const FormatException('Invalid library document.');
    }
  }
}
