import 'package:watchvault/core/models/media_item.dart';

import '../../features/library/application/library_controller.dart';

class DetailsRouteArguments {
  const DetailsRouteArguments({
    required this.item,
    required this.heroTag,
    this.librarySession,
  });

  final MediaItem item;
  final String heroTag;
  final LibraryController? librarySession;

  bool get isValid => heroTag.trim().isNotEmpty;
}
