import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

import '../../../core/models/media_item.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/archive_motion.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/archive_wordmark.dart';
import '../../../core/widgets/cinematic_backdrop.dart';
import '../../../core/widgets/cinematic_title.dart';
import '../../catalog/presentation/catalog_facts.dart';
import '../../library/application/library_scope.dart';

class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel({super.key, required this.items});

  final List<MediaItem> items;

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  int _index = 0;
  double _drag = 0;

  @override
  void didUpdateWidget(FeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.items.length) _index = 0;
  }

  void _select(int index) {
    if (index >= 0 && index < widget.items.length) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return ArchiveWidth(
        child: Padding(
          padding: EdgeInsets.all(ArchiveLayout.gutter(context)),
          child: const ArchiveWordmark(),
        ),
      );
    }
    final item = widget.items[_index];
    final library = LibraryScope.of(context);
    return GestureDetector(
      onHorizontalDragStart: (_) => _drag = 0,
      onHorizontalDragUpdate: (details) => _drag += details.primaryDelta ?? 0,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        final direction = velocity.abs() >= kMinFlingVelocity
            ? velocity
            : _drag;
        if (direction.abs() >= 40) _select(_index + (direction < 0 ? 1 : -1));
      },
      child: CinematicBackdrop(
        featured: true,
        animateArtwork: true,
        path: item.catalogBackdropPath,
        header: const ArchiveWidth(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ArchiveWordmark(),
            ),
          ),
        ),
        content: (context, cinematic) {
          final colors = Theme.of(context).colorScheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSwitcher(
                duration: ArchiveMotion.duration(
                  context,
                  ArchiveMotion.component,
                ),
                switchInCurve: ArchiveMotion.enter,
                switchOutCurve: ArchiveMotion.exit,
                layoutBuilder: (current, _) =>
                    current ?? const SizedBox.shrink(),
                child: ConstrainedBox(
                  key: ValueKey(item.key),
                  constraints: const BoxConstraints(maxWidth: 690),
                  child: CinematicTitle(
                    item.title,
                    maxLines: 3,
                    reserveFor: widget.items.map((title) => title.title),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              CatalogFacts(item: item),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                    ),
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.details,
                      arguments: DetailsRouteArguments(
                        item: item,
                        heroTag: 'featured-${item.key.value}',
                      ),
                    ),
                    icon: const Icon(Icons.arrow_outward),
                    label: const Text('View details'),
                  ),
                  ListenableBuilder(
                    listenable: library,
                    builder: (context, _) {
                      final saved = library.entryFor(item.key) != null;
                      return IconButton.outlined(
                        style: IconButton.styleFrom(
                          foregroundColor: colors.onSurface,
                          minimumSize: const Size(48, 48),
                        ),
                        tooltip: saved ? 'Saved in library' : 'Save to library',
                        onPressed: !library.canWrite
                            ? null
                            : () async {
                                if (saved) {
                                  await Navigator.of(context).pushNamed(
                                    AppRoutes.details,
                                    arguments: DetailsRouteArguments(
                                      item: item,
                                      heroTag: 'featured-${item.key.value}',
                                    ),
                                  );
                                  return;
                                }
                                await library.add(item);
                                if (!context.mounted || library.disposed) {
                                  return;
                                }
                                if (library.errorMessage case final error?) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error)),
                                  );
                                }
                              },
                        icon: AnimatedSwitcher(
                          duration: ArchiveMotion.duration(
                            context,
                            ArchiveMotion.micro,
                          ),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Icon(
                            saved
                                ? Icons.bookmark
                                : Icons.bookmark_add_outlined,
                            key: ValueKey(saved),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              if (widget.items.length > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: _index > 0 ? () => _select(_index - 1) : null,
                      tooltip: 'Previous featured title',
                      color: colors.onSurface,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Semantics(
                      liveRegion: true,
                      label:
                          'Featured title ${_index + 1} of ${widget.items.length}',
                      excludeSemantics: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            var index = 0;
                            index < widget.items.length;
                            index++
                          )
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: AnimatedContainer(
                                duration: ArchiveMotion.duration(
                                  context,
                                  ArchiveMotion.component,
                                ),
                                curve: ArchiveMotion.enter,
                                width: index == _index ? 18 : 5,
                                height: 4,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: index == _index
                                        ? colors.primary
                                        : colors.onSurface.withValues(
                                            alpha: .6,
                                          ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _index + 1 < widget.items.length
                          ? () => _select(_index + 1)
                          : null,
                      tooltip: 'Next featured title',
                      color: colors.onSurface,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
