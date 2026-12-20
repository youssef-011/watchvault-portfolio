import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/media_key.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/archive_motion.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../../core/widgets/media_card.dart';
import '../../../core/widgets/media_card_sizing.dart';
import '../application/library_controller.dart';
import '../application/library_scope.dart';
import '../domain/add_title_result.dart';
import '../domain/library_item.dart';
import '../domain/watch_status.dart';
import '../domain/watch_status_label.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, this.loadMedia});

  final Future<MediaItem> Function(MediaKey)? loadMedia;

  static const _tabs = [
    _LibraryTab(
      status: WatchStatus.wantToWatch,
      label: 'Want to Watch',
      emptyIcon: Icons.bookmark_border,
      emptyTitle: 'Nothing on your list yet',
      emptySubtitle: 'Save movies and series you want to watch.',
    ),
    _LibraryTab(
      status: WatchStatus.watching,
      label: 'Watching',
      emptyIcon: Icons.play_circle_outline,
      emptyTitle: 'Not watching anything',
      emptySubtitle: 'Titles you are watching will appear here.',
    ),
    _LibraryTab(
      status: WatchStatus.watched,
      label: 'Watched',
      emptyIcon: Icons.check_circle_outline,
      emptyTitle: 'No finished titles yet',
      emptySubtitle: 'Mark a title as watched to see it here.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = LibraryScope.of(context);
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Library'),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: AppSpacing.lg,
                top: AppSpacing.xs,
              ),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => FloatingActionButton.extended(
                  tooltip: 'Add a manual title',
                  elevation: 0,
                  heroTag: null,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppSpacing.radiusMd),
                    ),
                  ),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  onPressed: controller.canWrite
                      ? () => _openAddTitle(context, controller)
                      : null,
                  icon: const Icon(Icons.add),
                  label: Text(
                    MediaQuery.textScalerOf(context).scale(14) > 21
                        ? 'Add'
                        : 'Add title',
                  ),
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(
              MediaQuery.textScalerOf(context).scale(26) + 30,
            ),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => TabBar(
                isScrollable: MediaQuery.textScalerOf(context).scale(14) > 19,
                tabs: [
                  for (final tab in _tabs)
                    Tab(
                      height: MediaQuery.textScalerOf(context).scale(26) + 30,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(tab.label, maxLines: 1),
                          Text(
                            '${controller.countFor(tab.status)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        body: ArchiveWidth(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => LoadStateView(
              key: ObjectKey(controller),
              status: controller.loadState,
              errorMessage: controller.errorMessage,
              onRetry: controller.canRetry
                  ? () => unawaited(controller.load())
                  : null,
              childBuilder: (context) => Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TabBarView(
                      children: [
                        for (final tab in _tabs)
                          _LibraryGrid(
                            tab: tab,
                            controller: controller,
                            loadMedia: loadMedia,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryTab {
  const _LibraryTab({
    required this.status,
    required this.label,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  final WatchStatus status;
  final String label;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
}

class _LibraryGrid extends StatelessWidget {
  const _LibraryGrid({
    required this.tab,
    required this.controller,
    required this.loadMedia,
  });

  final _LibraryTab tab;
  final LibraryController controller;
  final Future<MediaItem> Function(MediaKey)? loadMedia;

  @override
  Widget build(BuildContext context) {
    final items = controller.itemsByStatus(tab.status);

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: controller.load,
        child: LayoutBuilder(
          builder: (context, constraints) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: EmptyState(
                  icon: tab.emptyIcon,
                  title: tab.emptyTitle,
                  subtitle: tab.emptySubtitle,
                  action: FilledButton.tonal(
                    onPressed: () => _openAddTitle(context, controller),
                    child: const Text('Add title'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gutter = ArchiveLayout.gutter(context);
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              gutter,
              AppSpacing.sm,
              gutter,
              AppSpacing.xxl,
            ),
            gridDelegate: mediaCardGridDelegate(
              context,
              constraints.maxWidth - gutter * 2,
              managing: true,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final libraryItem = items[index];
              final item = libraryItem.media;
              final heroTag = 'library-${tab.status.name}-${item.key.value}';
              return LayoutBuilder(
                builder: (context, constraints) => ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    final currentItem =
                        controller.itemFor(libraryItem.key) ?? libraryItem;
                    return _CatalogTile(
                      key: ValueKey(currentItem.key),
                      media: currentItem.media,
                      loadMedia: controller.accountLibrary ? loadMedia : null,
                      builder: (media) => MediaCard(
                        item: media,
                        heroTag: heroTag,
                        width: constraints.maxWidth,
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.details,
                          arguments: DetailsRouteArguments(
                            item: media,
                            heroTag: heroTag,
                            librarySession: controller,
                          ),
                        ),
                        onLongPress: () => unawaited(
                          _showQuickActions(
                            context,
                            controller,
                            currentItem.copyWith(media: media),
                          ),
                        ),
                        action: IconButton(
                          tooltip: 'Manage ${media.title}',
                          icon: const Icon(Icons.more_horiz),
                          onPressed: controller.canWrite
                              ? () => _showQuickActions(
                                  context,
                                  controller,
                                  currentItem.copyWith(media: media),
                                )
                              : null,
                        ),
                        userRating: tab.status == WatchStatus.watched
                            ? currentItem.entry.userRating
                            : null,
                        libraryStatusLabel: currentItem.entry.status.label,
                        libraryStatusIcon: _statusIcon(
                          currentItem.entry.status,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CatalogTile extends StatefulWidget {
  const _CatalogTile({
    super.key,
    required this.media,
    required this.loadMedia,
    required this.builder,
  });

  final MediaItem media;
  final Future<MediaItem> Function(MediaKey)? loadMedia;
  final Widget Function(MediaItem) builder;

  @override
  State<_CatalogTile> createState() => _CatalogTileState();
}

class _CatalogTileState extends State<_CatalogTile> {
  Future<MediaItem>? _metadata;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled && widget.media.id > 0) {
      _metadata ??= widget.loadMedia?.call(widget.media.key);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<MediaItem>(
    future: _metadata,
    builder: (context, snapshot) =>
        widget.builder(snapshot.data ?? widget.media),
  );
}

IconData _statusIcon(WatchStatus status) => switch (status) {
  WatchStatus.wantToWatch => Icons.bookmark_border,
  WatchStatus.watching => Icons.play_circle_outline,
  WatchStatus.watched => Icons.check_circle_outline,
};

Future<void> _openAddTitle(
  BuildContext context,
  LibraryController controller,
) async {
  final result = await Navigator.of(context)
      .pushNamed<AddTitleResult>(AppRoutes.addTitle);
  if (!context.mounted || result == null || !controller.canWrite) {
    return;
  }
  await controller.addTitle(result);
  if (!context.mounted || controller.disposed) {
    return;
  }
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(controller.errorMessage ?? 'Added')));
}

Future<void> _showQuickActions(
  BuildContext context,
  LibraryController controller,
  LibraryItem item,
) async {
  final wide = MediaQuery.sizeOf(context).width >= ArchiveLayout.railBreakpoint;
  final messenger = ScaffoldMessenger.of(context);
  final page = ModalRoute.of(context);
  Widget actions(BuildContext sheetContext) {
    if (!identical(LibraryScope.of(sheetContext), controller)) {
      return const SafeArea(
        child: ListTile(title: Text('This library is no longer active.')),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                item.media.title,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final status in WatchStatus.values)
              ListTile(
                title: Text(status.label),
                trailing: status == item.entry.status
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(
                    _runEntryMutation(
                      messenger,
                      page,
                      controller,
                      () => controller.setStatus(item.key, status),
                    ),
                  );
                },
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove from library'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                unawaited(
                  _runEntryMutation(
                    messenger,
                    page,
                    controller,
                    () => controller.remove(item.key),
                    successMessage: 'Removed from library',
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  if (wide) {
    await showDialog<void>(
      context: context,
      animationStyle: ArchiveMotion.style(context, ArchiveMotion.component),
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: actions(context),
        ),
      ),
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: ArchiveMotion.style(
        context,
        ArchiveMotion.component,
      ),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .78,
        ),
        child: actions(context),
      ),
    );
  }
}

Future<void> _runEntryMutation(
  ScaffoldMessengerState messenger,
  ModalRoute<dynamic>? page,
  LibraryController controller,
  Future<void> Function() mutation, {
  String? successMessage,
}) async {
  if (!controller.canWrite) return;
  await mutation();
  if (!messenger.mounted || controller.disposed || page?.isCurrent == false) {
    return;
  }
  final message = controller.errorMessage ?? successMessage;
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
