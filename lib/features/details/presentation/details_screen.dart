import 'dart:async';

import 'package:flutter/material.dart';
import 'package:watchvault/core/models/load_status.dart';
import 'package:watchvault/core/models/media_item.dart';

import 'package:watchvault/features/catalog/application/catalog_scope.dart';
import 'package:watchvault/features/details/application/details_controller.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/archive_motion.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/cinematic_backdrop.dart';
import '../../../core/widgets/cinematic_title.dart';
import '../../catalog/data/tmdb_image_url.dart';
import '../../catalog/presentation/catalog_facts.dart';
import 'catalog_shelf.dart';
import 'details_editorial.dart';
import 'personal_rating.dart';
import '../../../core/widgets/poster_image.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../library/application/library_controller.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/library_entry.dart';
import '../../library/domain/watch_status.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.item, required this.heroTag});

  final MediaItem item;
  final String heroTag;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late final DetailsController _detailsController;
  bool _initialized = false;
  double? _ratingDraft;
  LibraryController? _ratingSession;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _detailsController = DetailsController(
      catalog: CatalogScope.of(context),
      item: widget.item,
    );
    unawaited(_detailsController.load());
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = LibraryScope.of(context);
    return ListenableBuilder(
      listenable: _detailsController,
      builder: (context, _) => ListenableBuilder(
        listenable: library,
        builder: (context, _) => _buildDetails(context, library),
      ),
    );
  }

  Widget _buildDetails(BuildContext context, LibraryController library) {
    final details = _detailsController.details;
    final item = details?.item ?? widget.item;
    final entry = library.entryFor(item.key);
    final posterAvailable =
        posterUrl(details?.item.posterPath ?? item.posterPath) != null;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leading: BackButton(
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            Navigator.maybePop(context);
          },
        ),
        title: Text('Details', style: Theme.of(context).textTheme.titleMedium),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CinematicBackdrop(
                path: details?.backdropPath ?? item.catalogBackdropPath,
                content: (context, cinematic) {
                  final poster = SizedBox(
                    width: 82,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      child: AspectRatio(
                        aspectRatio: 2 / 3,
                        child: HeroMode(
                          enabled: !MediaQuery.disableAnimationsOf(context),
                          child: Hero(
                            tag: widget.heroTag,
                            transitionOnUserGestures: true,
                            child: PosterImage(item: details?.item ?? item),
                          ),
                        ),
                      ),
                    ),
                  );
                  return LayoutBuilder(
                    builder: (context, box) {
                      final beside =
                          scale <= 1.4 &&
                          (box.maxWidth >= 540 ||
                              (posterAvailable && box.maxWidth >= 260));
                      final title = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CinematicTitle(item.title),
                          const SizedBox(height: AppSpacing.sm),
                          CatalogFacts(item: item, details: details),
                          if (entry == null &&
                              library.loadState == LoadStatus.ready) ...[
                            const SizedBox(height: AppSpacing.md),
                            _libraryControls(context, library, entry),
                          ],
                        ],
                      );
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (beside && (posterAvailable || !cinematic)) ...[
                            poster,
                            const SizedBox(width: AppSpacing.lg),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!beside && posterAvailable) ...[
                                  SizedBox(width: 63, child: poster),
                                  const SizedBox(height: AppSpacing.sm),
                                ],
                                title,
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              ArchiveWidth(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    ArchiveLayout.gutter(context),
                    AppSpacing.lg,
                    ArchiveLayout.gutter(context),
                    AppSpacing.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (entry != null ||
                          library.loadState != LoadStatus.ready)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: LoadStateView(
                            key: ObjectKey(library),
                            compact: true,
                            status: library.loadState,
                            errorMessage: library.errorMessage,
                            onRetry: library.canRetry
                                ? () => unawaited(library.load())
                                : null,
                            childBuilder: (context) =>
                                _libraryControls(context, library, entry),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: Text(
                            'Personal rating · Not rated',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      if (_detailsController.status == LoadStatus.error)
                        LoadStateView(
                          status: LoadStatus.error,
                          compact: true,
                          errorMessage: _detailsController.errorMessage,
                          onRetry: _detailsController.load,
                          childBuilder: (context) => const SizedBox.shrink(),
                        ),
                      if (_detailsController.status == LoadStatus.loading &&
                          item.id >= 0)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Loading title details',
                        ),
                      DetailsEditorial(
                        overview: details?.item.overview ?? item.overview,
                        details: details,
                      ),
                      if (details?.similar.isNotEmpty ?? false) ...[
                        const SizedBox(height: AppSpacing.xl),
                        CatalogShelf(
                          title: 'Similar titles',
                          items: details!.similar,
                          tag: 'similar-${item.key.value}',
                        ),
                      ],
                      if (details?.recommendations.isNotEmpty ?? false) ...[
                        const SizedBox(height: AppSpacing.xl),
                        CatalogShelf(
                          title: 'Recommendations',
                          items: details!.recommendations,
                          tag: 'recommended-${item.key.value}',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _libraryControls(
    BuildContext context,
    LibraryController controller,
    LibraryEntry? entry,
  ) => entry == null
      ? FilledButton.icon(
          key: const ValueKey('add-to-library'),
          onPressed: !controller.canWrite
              ? null
              : () => _runMutation(
                  context,
                  controller,
                  () => controller.add(widget.item),
                  successMessage: 'Added',
                ),
          icon: const Icon(Icons.bookmark_add_outlined),
          label: const Text('Add to library'),
        )
      : Column(
          key: const ValueKey('library-status-controls'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<WatchStatus>(
              direction: MediaQuery.textScalerOf(context).scale(14) > 21
                  ? Axis.vertical
                  : Axis.horizontal,
              segments: const [
                ButtonSegment(
                  value: WatchStatus.wantToWatch,
                  label: Text('Want'),
                ),
                ButtonSegment(
                  value: WatchStatus.watching,
                  label: Text('Watching'),
                ),
                ButtonSegment(
                  value: WatchStatus.watched,
                  label: Text('Watched'),
                ),
              ],
              selected: {entry.status},
              onSelectionChanged: !controller.canWrite
                  ? null
                  : (selection) => _runMutation(
                      context,
                      controller,
                      () => controller.setStatus(
                        widget.item.key,
                        selection.first,
                      ),
                    ),
            ),
            if (entry.status == WatchStatus.watched)
              Column(
                key: const ValueKey('rating-visible'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  AnimatedSwitcher(
                    duration: ArchiveMotion.duration(
                      context,
                      ArchiveMotion.micro,
                    ),
                    child: Text(
                      'Your rating: ${entry.userRating?.toStringAsFixed(1) ?? '—'}',
                      key: ValueKey(entry.userRating),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  PersonalRating(
                    value:
                        identical(_ratingSession, controller) &&
                            _ratingDraft != null
                        ? _ratingDraft!
                        : entry.userRating ?? 0,
                    onChanged: !controller.canWrite
                        ? null
                        : (rating) {
                            setState(() {
                              _ratingSession = controller;
                              _ratingDraft = rating;
                            });
                          },
                    onChangeEnd: !controller.canWrite
                        ? null
                        : (rating) {
                            setState(() => _ratingDraft = null);
                            final halfStep = (rating * 2).round() / 2;
                            _runMutation(
                              context,
                              controller,
                              () => controller.setRating(
                                widget.item.key,
                                halfStep == 0 ? null : halfStep,
                              ),
                            );
                          },
                  ),
                  if (entry.userRating != null)
                    TextButton(
                      onPressed: !controller.canWrite
                          ? null
                          : () => _runMutation(
                              context,
                              controller,
                              () => controller.setRating(widget.item.key, null),
                            ),
                      child: const Text('Clear rating'),
                    ),
                ],
              ),
            TextButton(
              onPressed: !controller.canWrite
                  ? null
                  : () => _runMutation(
                      context,
                      controller,
                      () => controller.remove(widget.item.key),
                      successMessage: 'Removed from library',
                    ),
              child: const Text('Remove from library'),
            ),
          ],
        );
}

void _runMutation(
  BuildContext context,
  LibraryController controller,
  Future<void> Function() mutation, {
  String? successMessage,
}) {
  unawaited(() async {
    if (!controller.canWrite) return;
    final route = ModalRoute.of(context);
    await mutation();
    if (!context.mounted || controller.disposed || route?.isCurrent == false) {
      return;
    }
    final message = controller.errorMessage ?? successMessage;
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 2200),
        ),
      );
  }());
}
