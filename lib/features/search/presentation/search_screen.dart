import 'package:flutter/material.dart';
import 'package:watchvault/core/models/media_item.dart';
import 'package:watchvault/features/catalog/application/catalog_scope.dart';
import 'package:watchvault/features/search/application/search_results_controller.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/media_card.dart';
import '../../../core/widgets/media_card_sizing.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/watch_status.dart';
import '../../library/domain/watch_status_label.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _textController = TextEditingController();
  late final SearchResultsController _resultsController;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _resultsController = SearchResultsController(
      catalog: CatalogScope.of(context),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _resultsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Search')),
    body: ArchiveWidth(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              ArchiveLayout.gutter(context),
              AppSpacing.md,
              ArchiveLayout.gutter(context),
              AppSpacing.xl,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ArchiveLayout.utilityWidth,
                ),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  controller: _textController,
                  onChanged: (query) {
                    setState(() {});
                    _resultsController.setQuery(query);
                  },
                  decoration: InputDecoration(
                    labelText: 'Search movies and series',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHigh,
                    suffixIcon: _textController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _textController.clear();
                              _resultsController.setQuery('');
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
              ),
            ),
          ),
          if (_textController.text.trim().length < 2)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: ArchiveLayout.gutter(context),
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.discovery),
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Browse genres'),
                ),
              ),
            ),
          Expanded(
            child: ListenableBuilder(
              listenable: _resultsController,
              builder: (context, _) => AnimatedSwitcher(
                duration: ArchiveLayout.transition(context),
                child: _buildResults(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildResults() {
    switch (_resultsController.status) {
      case SearchResultsStatus.idle:
        return const KeyedSubtree(
          key: ValueKey('search-prompt'),
          child: EmptyState(
            icon: Icons.search,
            title: 'Find something to watch',
            subtitle: 'Search by movie or series title.',
          ),
        );
      case SearchResultsStatus.loading:
        return const EmptyState(
          key: ValueKey('search-loading'),
          icon: Icons.search_rounded,
          title: 'Searching the catalog',
          subtitle: 'Looking for matching movies and series.',
          action: LinearProgressIndicator(semanticsLabel: 'Searching catalog'),
        );
      case SearchResultsStatus.error:
        return EmptyState(
          key: const ValueKey('search-error'),
          icon: Icons.error_outline,
          title: 'Something went wrong',
          subtitle: _resultsController.errorMessage ?? 'Try again.',
          action: FilledButton(
            onPressed: _resultsController.retry,
            child: const Text('Retry'),
          ),
        );
      case SearchResultsStatus.ready:
        final results = _resultsController.results;
        if (results.isEmpty) {
          return KeyedSubtree(
            key: const ValueKey('search-no-results'),
            child: EmptyState(
              icon: Icons.search_off,
              title: 'No results for “${_resultsController.query}”',
              subtitle: 'Try another movie or series title.',
            ),
          );
        }
        return KeyedSubtree(
          key: const ValueKey('search-results'),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gutter = ArchiveLayout.gutter(context);
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      0,
                      gutter,
                      AppSpacing.md,
                    ),
                    sliver: SliverGrid.builder(
                      gridDelegate: mediaCardGridDelegate(
                        context,
                        constraints.maxWidth - gutter * 2,
                      ),
                      itemCount: results.length,
                      itemBuilder: (context, index) =>
                          _resultCard(context, results[index]),
                    ),
                  ),
                  if (_resultsController.hasMore)
                    SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            children: [
                              if (_resultsController.pageError
                                  case final error?)
                                Text(error),
                              TextButton(
                                onPressed: _resultsController.loadingMore
                                    ? null
                                    : _resultsController.loadMore,
                                child: Text(
                                  _resultsController.loadingMore
                                      ? 'Loading more…'
                                      : _resultsController.pageError == null
                                      ? 'Load more titles'
                                      : 'Retry loading more',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
    }
  }

  Widget _resultCard(BuildContext context, MediaItem item) => LayoutBuilder(
    builder: (context, constraints) {
      final heroTag = 'search-${item.key.value}';
      final library = LibraryScope.of(context);
      return ListenableBuilder(
        listenable: library,
        builder: (context, _) {
          final status = library.entryFor(item.key)?.status;
          return MediaCard(
            item: item,
            heroTag: heroTag,
            width: constraints.maxWidth,
            libraryStatusLabel: status?.label,
            libraryStatusIcon: _statusIcon(status),
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.details,
              arguments: DetailsRouteArguments(item: item, heroTag: heroTag),
            ),
          );
        },
      );
    },
  );

  IconData? _statusIcon(WatchStatus? status) => switch (status) {
    WatchStatus.wantToWatch => Icons.bookmark_border,
    WatchStatus.watching => Icons.play_circle_outline,
    WatchStatus.watched => Icons.check_circle_outline,
    null => null,
  };
}
