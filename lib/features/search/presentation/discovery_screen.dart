import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/load_status.dart';
import '../../../core/models/media_type.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/media_card.dart';
import '../../../core/widgets/media_card_sizing.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/watch_status_label.dart';
import '../../catalog/application/catalog_scope.dart';
import '../../catalog/application/discovery_controller.dart';
import '../../catalog/domain/catalog_discovery.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key, this.collection});

  final CatalogCollection? collection;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  DiscoveryController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final controller = _controller = DiscoveryController(
      CatalogScope.of(context),
      widget.collection,
    );
    unawaited(
      widget.collection == null
          ? controller.loadGenres(MediaType.movie)
          : controller.load(),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final library = LibraryScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.collection?.label ?? 'Browse genres')),
      body: ArchiveWidth(
        child: ListenableBuilder(
          listenable: Listenable.merge([controller, library]),
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) {
              final gutter = ArchiveLayout.gutter(context);
              return CustomScrollView(
                slivers: [
                  if (widget.collection == null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        gutter,
                        AppSpacing.sm,
                        gutter,
                        AppSpacing.lg,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                for (final type in MediaType.values)
                                  ChoiceChip(
                                    label: Text(
                                      type == MediaType.movie
                                          ? 'Movies'
                                          : 'Series',
                                    ),
                                    selected: controller.type == type,
                                    onSelected: (selected) {
                                      if (selected && controller.type != type) {
                                        controller.loadGenres(type);
                                      }
                                    },
                                  ),
                              ],
                            ),
                            if (controller.genres.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  for (final genre in controller.genres)
                                    FilterChip(
                                      label: Text(genre.name),
                                      showCheckmark: false,
                                      selectedColor: Theme.of(context)
                                          .colorScheme
                                          .secondaryContainer,
                                      labelStyle:
                                          genre.id == controller.genre?.id
                                          ? TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSecondaryContainer,
                                            )
                                          : null,
                                      selected:
                                          genre.id == controller.genre?.id,
                                      onSelected: (selected) {
                                        if (selected) {
                                          controller.selectGenre(genre);
                                        }
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (controller.status != LoadStatus.ready)
                    SliverToBoxAdapter(
                      child: LoadStateView(
                        compact: true,
                        status: controller.status,
                        loadingLabel: 'Loading catalog',
                        errorMessage: controller.errorMessage,
                        onRetry:
                            widget.collection == null &&
                                controller.genre == null
                            ? () => controller.loadGenres(controller.type)
                            : controller.load,
                        childBuilder: (_) => const SizedBox.shrink(),
                      ),
                    )
                  else if (controller.items.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.all(gutter),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          widget.collection == null && controller.genre == null
                              ? (controller.genres.isEmpty
                                    ? 'No genres available.'
                                    : 'Select a genre to see titles.')
                              : 'No titles found.',
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    sliver: SliverGrid.builder(
                      gridDelegate: mediaCardGridDelegate(
                        context,
                        box.maxWidth - gutter * 2,
                      ),
                      itemCount: controller.items.length,
                      itemBuilder: (context, index) {
                        final item = controller.items[index];
                        final tag = 'discovery-${item.key.value}';
                        return LayoutBuilder(
                          builder: (context, bounds) => MediaCard(
                            item: item,
                            heroTag: tag,
                            width: bounds.maxWidth,
                            libraryStatusLabel: library
                                .entryFor(item.key)
                                ?.status
                                .label,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.details,
                              arguments: DetailsRouteArguments(
                                item: item,
                                heroTag: tag,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (controller.nextPage != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(gutter),
                        child: Column(
                          children: [
                            if (controller.errorMessage case final error?)
                              Text(error),
                            TextButton(
                              onPressed: controller.loadingMore
                                  ? null
                                  : controller.loadMore,
                              child: Text(
                                controller.loadingMore
                                    ? 'Loading more…'
                                    : controller.errorMessage == null
                                    ? 'Load more titles'
                                    : 'Retry loading more',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xl),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
