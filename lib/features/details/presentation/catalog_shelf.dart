import 'package:flutter/material.dart';

import '../../../core/models/media_item.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/details_route_arguments.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/media_card.dart';
import '../../../core/widgets/media_card_sizing.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/watch_status_label.dart';

class CatalogShelf extends StatefulWidget {
  const CatalogShelf({
    super.key,
    required this.title,
    required this.items,
    required this.tag,
  });

  final String title;
  final List<MediaItem> items;
  final String tag;

  @override
  State<CatalogShelf> createState() => _CatalogShelfState();
}

class _CatalogShelfState extends State<CatalogShelf> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(BuildContext context, double delta) {
    final offset = (_scroll.offset + delta).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    final duration = ArchiveLayout.transition(context);
    if (duration == Duration.zero) {
      _scroll.jumpTo(offset);
    } else {
      _scroll.animateTo(offset, duration: duration, curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth * .34).clamp(98.0, 156.0);
      final overflows =
          widget.items.length * (width + AppSpacing.sm) - AppSpacing.sm >
          box.maxWidth;
      final library = LibraryScope.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (overflows)
                for (final direction in [-1, 1])
                  IconButton(
                    tooltip: direction < 0
                        ? 'Previous ${widget.title}'
                        : 'Next ${widget.title}',
                    onPressed: () =>
                        _move(context, direction * (width + AppSpacing.sm) * 2),
                    icon: Icon(
                      direction < 0 ? Icons.chevron_left : Icons.chevron_right,
                    ),
                  ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: mediaCardHeight(context, width),
            child: ListView.separated(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              itemCount: widget.items.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final item = widget.items[index];
                final tag = '${widget.tag}-${item.key.value}';
                return ListenableBuilder(
                  listenable: library,
                  builder: (context, _) => MediaCard(
                    item: item,
                    width: width,
                    heroTag: tag,
                    libraryStatusLabel: library
                        .entryFor(item.key)
                        ?.status
                        .label,
                    onTap: () => Navigator.of(context).pushNamed(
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
        ],
      );
    },
  );
}
