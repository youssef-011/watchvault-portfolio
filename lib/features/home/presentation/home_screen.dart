import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/load_status.dart';
import '../../catalog/domain/catalog_discovery.dart';
import 'featured_carousel.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/media_card.dart';
import '../../../core/widgets/media_card_sizing.dart';
import '../../catalog/application/catalog_scope.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/watch_status.dart';
import '../../library/domain/watch_status_label.dart';
import '../application/home_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenLibrary});

  final VoidCallback? onOpenLibrary;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeController _controller;
  bool _initialized = false;
  Timer? _retry;
  int _attempts = 0;

  void _scheduleRecovery() {
    if (!_controller.offline) {
      _retry?.cancel();
      _retry = null;
      _attempts = 0;
    } else if (_retry == null && _attempts < 4) {
      _retry = Timer(Duration(seconds: [3, 8, 20, 40][_attempts++]), () async {
        await _controller.recover();
        _retry = null;
        if (mounted) _scheduleRecovery();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _controller = HomeController(catalog: CatalogScope.of(context));
    _controller.addListener(_scheduleRecovery);
    unawaited(_controller.loadIfNeeded());
  }

  @override
  void dispose() {
    _retry?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _controller.loadAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: FeaturedCarousel(
                items: _controller
                    .section(HomeSection.trending)
                    .items
                    .where((item) => item.catalogBackdropPath != null)
                    .take(4)
                    .toList(),
              ),
            ),
            SliverToBoxAdapter(
              child: ArchiveWidth(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: ArchiveLayout.gutter(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final section in HomeSection.values)
                        if (!_controller.offline ||
                            _controller.section(section).items.isNotEmpty)
                          _MediaShelf(
                            controller: _controller,
                            section: section,
                          ),
                      if (_controller.offline)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxl,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.cloud_off_outlined,
                                size: 44,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                "You're offline",
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              const Text(
                                'Reconnect to explore movies and TV shows.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton(
                                onPressed: _controller.recover,
                                child: const Text('Try again'),
                              ),
                              if (widget.onOpenLibrary != null)
                                TextButton(
                                  onPressed: widget.onOpenLibrary,
                                  child: const Text('Go to your library'),
                                ),
                            ],
                          ),
                        ),
                      if (!_controller.offline)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.discovery,
                            ),
                            icon: const Icon(Icons.explore_outlined),
                            label: const Text('Browse genres'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    ),
  );
}

class _MediaShelf extends StatefulWidget {
  const _MediaShelf({required this.controller, required this.section});

  final HomeController controller;
  final HomeSection section;

  @override
  State<_MediaShelf> createState() => _MediaShelfState();
}

class _MediaShelfState extends State<_MediaShelf> {
  final _scroll = ScrollController();

  String get title => switch (widget.section) {
    HomeSection.trending => 'Trending',
    HomeSection.popularMovies => 'Popular Movies',
    HomeSection.popularSeries => 'Popular Series',
    HomeSection.topRatedMovies => 'Top Rated Movies',
    HomeSection.topRatedSeries => 'Top Rated Series',
    HomeSection.upcomingMovies => 'Upcoming Movies',
  };

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _advance(BuildContext context, double amount) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final offset = (position.pixels + amount).clamp(
      0.0,
      position.maxScrollExtent,
    );
    final duration = ArchiveLayout.transition(context);
    if (duration == Duration.zero) {
      _scroll.jumpTo(offset);
    } else {
      unawaited(
        _scroll.animateTo(offset, duration: duration, curve: Curves.easeOut),
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final state = widget.controller.section(widget.section);
      final theme = Theme.of(context);
      final lead = widget.section == HomeSection.trending;
      final cardWidth = (constraints.maxWidth * (lead ? .35 : .32)).clamp(
        115.0,
        lead ? 161.0 : 142.0,
      );
      final step = cardWidth + AppSpacing.md;
      final scrollable =
          state.status == LoadStatus.ready &&
          state.items.length * step - AppSpacing.md > constraints.maxWidth;
      return Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.lg,
          bottom: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!lead) const Divider(height: 1),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: lead
                            ? theme.textTheme.headlineSmall
                            : theme.textTheme.titleLarge,
                      ),
                    ),
                  ),
                ),
                if (scrollable) ...[
                  IconButton(
                    tooltip: 'Previous $title titles',
                    onPressed: () => _advance(context, -step),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next $title titles',
                    onPressed: () => _advance(context, step),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ],
            ),
            LoadStateView(
              compact: true,
              status: state.items.isEmpty ? state.status : LoadStatus.ready,
              loadingLabel: 'Loading $title',
              loadingPlaceholder: SizedBox(
                height: mediaCardHeight(context, cardWidth),
                child: ClipRect(
                  child: LayoutBuilder(
                    builder: (context, box) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (
                          var index = 0;
                          index < (box.maxWidth / step).floor().clamp(1, 8);
                          index++
                        )
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpacing.md,
                            ),
                            child: SizedBox(
                              width: cardWidth,
                              child: AspectRatio(
                                aspectRatio: 2 / 3,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color:
                                        theme.colorScheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              errorMessage: state.errorMessage,
              onRetry: () =>
                  unawaited(widget.controller.loadSection(widget.section)),
              childBuilder: (context) => SizedBox(
                height: mediaCardHeight(context, cardWidth),
                child: ListView.separated(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  itemCount: state.items.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final item = state.items[index];
                    final tag = '${widget.section.name}-${item.key.value}';
                    final library = LibraryScope.of(context);
                    return ListenableBuilder(
                      listenable: library,
                      builder: (context, _) {
                        final status = library.entryFor(item.key)?.status;
                        return MediaCard(
                          item: item,
                          heroTag: tag,
                          width: cardWidth,
                          libraryStatusLabel: status?.label,
                          libraryStatusIcon: switch (status) {
                            WatchStatus.watched => Icons.check_circle_outline,
                            WatchStatus.watching => Icons.play_circle_outline,
                            _ => null,
                          },
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.details,
                            arguments: DetailsRouteArguments(
                              item: item,
                              heroTag: tag,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            if (state.status == LoadStatus.ready && state.items.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.discovery,
                    arguments: CatalogCollection.values.byName(
                      widget.section.name,
                    ),
                  ),
                  child: Text('Browse $title'),
                ),
              ),
          ],
        ),
      );
    },
  );
}
