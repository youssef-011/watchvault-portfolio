import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../models/media_type.dart';

class PosterPlaceholder extends StatelessWidget {
  const PosterPlaceholder({super.key, required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      image: true,
      label: 'Poster placeholder for ${item.title}',
      excludeSemantics: true,
      child: ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Center(
          child: Icon(
            item.type == MediaType.movie
                ? Icons.movie_outlined
                : Icons.tv_outlined,
            size: 30,
            color: colors.primary,
          ),
        ),
      ),
    );
  }
}
