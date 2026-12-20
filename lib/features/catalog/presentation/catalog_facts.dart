import 'package:flutter/material.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/media_details.dart';

class CatalogFacts extends StatelessWidget {
  const CatalogFacts({super.key, required this.item, this.details});

  final MediaItem item;
  final MediaDetails? details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dates = MaterialLocalizations.of(context);
    return DefaultTextStyle(
      style: theme.textTheme.bodyMedium!.copyWith(
        color: theme.colorScheme.onSurface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if ((details?.item.voteAverage ?? item.voteAverage)
                  case final score?)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: .72),
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'TMDB  '),
                          TextSpan(
                            text: score.toStringAsFixed(1),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const TextSpan(text: ' / 10'),
                        ],
                      ),
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                  ),
                ),
              Text(item.type == MediaType.movie ? 'Movie' : 'Series'),
              if (details?.releaseDate case final date?)
                Text(dates.formatShortDate(date))
              else if (item.year case final year?)
                Text('$year'),
              if (details?.runtimeMinutes case final minutes?)
                Text(_runtime(minutes)),
              if (details?.seasons case final seasons?)
                Text('$seasons ${seasons == 1 ? 'season' : 'seasons'}'),
              if (details?.episodes case final episodes?)
                Text('$episodes ${episodes == 1 ? 'episode' : 'episodes'}'),
            ],
          ),
          if (details?.genres.isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                details!.genres.take(4).join(' · '),
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  String _runtime(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    if (hours == 0) return '${remainder}m';
    return remainder == 0 ? '${hours}h' : '${hours}h ${remainder}m';
  }
}
