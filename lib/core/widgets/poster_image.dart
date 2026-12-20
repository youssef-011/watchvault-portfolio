import 'dart:async';

import 'package:flutter/material.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/features/catalog/data/tmdb_image_url.dart';

import 'poster_placeholder.dart';
import '../theme/archive_motion.dart';

class PosterImage extends StatelessWidget {
  const PosterImage({super.key, required this.item, this.size});

  final MediaItem item;
  final String? size;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final posterPath = item.posterPath;
        final physicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)
            : 342.0;
        final imageUrl = posterUrl(
          posterPath,
          size: size ?? posterSizeFor(physicalWidth),
        );
        if (imageUrl == null) {
          return PosterPlaceholder(item: item);
        }

        return _NetworkPoster(
          key: ValueKey(imageUrl),
          url: imageUrl,
          item: item,
        );
      },
    );
  }
}

class _NetworkPoster extends StatefulWidget {
  const _NetworkPoster({super.key, required this.url, required this.item});

  final String url;
  final MediaItem item;

  @override
  State<_NetworkPoster> createState() => _NetworkPosterState();
}

class _NetworkPosterState extends State<_NetworkPoster> {
  Timer? _retry;
  bool _retried = false;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image.network(
    widget.url,
    key: ValueKey(_retried),
    fit: BoxFit.cover,
    frameBuilder: (context, child, frame, synchronous) {
      if (synchronous) return child;
      return AnimatedSwitcher(
        duration: ArchiveMotion.duration(context, ArchiveMotion.micro),
        child: frame != null
            ? child
            : SizedBox.expand(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: const Center(child: Icon(Icons.local_movies_outlined)),
                ),
              ),
      );
    },
    errorBuilder: (context, error, stackTrace) {
      final transient = error is NetworkImageLoadException
          ? error.statusCode == 0 ||
                error.statusCode == 408 ||
                error.statusCode >= 500
          : error is! StateError;
      if (transient && !_retried) {
        _retry ??= Timer(const Duration(seconds: 3), () async {
          await NetworkImage(widget.url).evict();
          if (mounted) setState(() => _retried = true);
        });
      }
      return PosterPlaceholder(item: widget.item);
    },
  );
}
