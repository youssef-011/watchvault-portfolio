import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/platform/trailer_link.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_animated_size.dart';
import '../../catalog/data/tmdb_image_url.dart';
import '../../catalog/domain/media_details.dart';

class DetailsEditorial extends StatefulWidget {
  const DetailsEditorial({super.key, required this.overview, this.details});

  final String? overview;
  final MediaDetails? details;

  @override
  State<DetailsEditorial> createState() => _DetailsEditorialState();
}

class _DetailsEditorialState extends State<DetailsEditorial> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final theme = Theme.of(context);
      final details = widget.details;
      final overview = widget.overview ?? 'No overview available.';
      final trailer = details?.officialTrailer;
      final synopsis = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Overview', style: theme.textTheme.headlineSmall),
          if (details?.tagline case final tagline?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(tagline, style: theme.textTheme.titleMedium),
          ],
          const SizedBox(height: AppSpacing.sm),
          ArchiveAnimatedSize(
            child: Text(
              overview,
              style: theme.textTheme.bodyLarge,
              maxLines: _expanded ? null : 4,
              overflow: _expanded ? null : TextOverflow.ellipsis,
            ),
          ),
          if (overview.length > 120)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'Show less' : 'Read full synopsis'),
            ),
          if (details != null)
            for (final role in ['Director', 'Creator', 'Screenplay', 'Writer'])
              if (details.crew
                      .where((credit) => credit.role == role)
                      .map((credit) => credit.name)
                      .toSet()
                      .take(3)
                      .join(', ')
                  case final names when names.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    '$role · $names',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (trailer != null && box.maxWidth >= 690)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: synopsis,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 2, child: _Trailer(trailer)),
              ],
            )
          else ...[
            synopsis,
            if (trailer != null) ...[
              const SizedBox(height: AppSpacing.xl),
              _Trailer(trailer),
            ],
          ],
          if (details?.cast.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.xl),
            _Cast(details!.cast),
          ],
        ],
      );
    },
  );
}

class _Trailer extends StatelessWidget {
  const _Trailer(this.trailer);
  final CatalogTrailer trailer;

  Future<void> _open(BuildContext context) async {
    if (await openTrailer(trailer.url) || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Could not open the trailer.'),
        action: SnackBarAction(
          label: 'Copy link',
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: trailer.url.toString())),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Official trailer', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        if (trailer.thumbnail case final thumbnail?)
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.colorScheme.surfaceContainerHigh),
                  Image.network(
                    thumbnail.toString(),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => _open(context),
                      child: Center(
                        child: Semantics(
                          label: 'Play official trailer',
                          child: const CircleAvatar(
                            radius: 26,
                            backgroundColor: Color(0xe61b1511),
                            foregroundColor: Color(0xffffdf9d),
                            child: Icon(Icons.play_arrow_rounded, size: 35),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        TextButton.icon(
          onPressed: () => _open(context),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: const Text('Open official trailer'),
        ),
      ],
    );
  }
}

class _Cast extends StatelessWidget {
  const _Cast(this.cast);
  final List<CatalogCredit> cast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final width = (94 * scale).clamp(94.0, 154.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cast', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: width * 1.23 + 76 * scale,
          child: Scrollbar(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length.clamp(0, 20),
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                final credit = cast[index];
                final portrait = profileUrl(credit.profilePath);
                final placeholder = ColoredBox(
                  color: theme.colorScheme.surfaceContainerHigh,
                  child: const Center(child: Icon(Icons.person_outline)),
                );
                return SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                        child: AspectRatio(
                          aspectRatio: 4 / 5,
                          child: portrait == null
                              ? placeholder
                              : Image.network(
                                  portrait,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => placeholder,
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        credit.name,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        semanticsLabel: credit.name,
                      ),
                      Text(
                        credit.role,
                        style: theme.textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        semanticsLabel: credit.role,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
