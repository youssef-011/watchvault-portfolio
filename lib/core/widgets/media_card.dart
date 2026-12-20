import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../models/media_type.dart';
import '../theme/app_spacing.dart';
import 'poster_image.dart';
import 'poster_interaction.dart';

class MediaCard extends StatelessWidget {
  const MediaCard({
    super.key,
    required this.item,
    required this.heroTag,
    this.onTap,
    this.onLongPress,
    this.userRating,
    this.libraryStatusLabel,
    this.libraryStatusIcon,
    this.action,
    this.width = 140,
  });

  final MediaItem item;
  final String heroTag;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double? userRating;
  final String? libraryStatusLabel;
  final IconData? libraryStatusIcon;
  final Widget? action;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final metadata = [
      item.type == MediaType.movie ? 'Movie' : 'Series',
      if (item.year != null) '${item.year}',
      if (action == null && item.voteAverage != null)
        'TMDB\u00a0${item.voteAverage!.toStringAsFixed(1)}',
    ].join(' · ');
    final status = libraryStatusLabel;
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'View ${item.title}',
            button: true,
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: PosterInteraction(
                onTap: onTap,
                onLongPress: onLongPress,
                child: ExcludeSemantics(
                  child: HeroMode(
                    enabled: !MediaQuery.disableAnimationsOf(context),
                    child: Hero(
                      tag: heroTag,
                      transitionOnUserGestures: true,
                      child: PosterImage(item: item),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            metadata,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (action != null || status != null)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (status != null)
                        Tooltip(
                          message: status,
                          excludeFromSemantics: true,
                          child: Text(
                            status,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: switch (libraryStatusIcon) {
                                Icons.check_circle_outline => colors.tertiary,
                                Icons.play_circle_outline => colors.primary,
                                _ => colors.onSurfaceVariant,
                              },
                            ),
                          ),
                        ),
                      if (userRating != null)
                        Text(
                          'Your rating ${userRating!.toStringAsFixed(1)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                ?action,
              ],
            ),
        ],
      ),
    );
  }
}
