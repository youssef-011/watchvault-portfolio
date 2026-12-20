import 'package:flutter/material.dart';

import '../../features/catalog/data/tmdb_image_url.dart';
import '../theme/app_spacing.dart';
import '../theme/archive_motion.dart';
import 'archive_layout.dart';

/// Artwork is decorative. Its compact alternative keeps the same controls.
class CinematicBackdrop extends StatelessWidget {
  const CinematicBackdrop({
    super.key,
    required this.path,
    required this.content,
    this.header,
    this.featured = false,
    this.animateArtwork = false,
  });

  final String? path;
  final Widget Function(BuildContext, bool) content;
  final Widget? header;
  final bool featured;
  final bool animateArtwork;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final url = backdropUrl(
        path,
        box.maxWidth * MediaQuery.devicePixelRatioOf(context),
      );
      Widget frame(Widget? image, {bool loading = false}) {
        final cinematic = image != null || featured || loading;
        final theme = Theme.of(context);
        final heroTheme = cinematic
            ? theme.copyWith(
                textTheme: theme.textTheme.apply(
                  bodyColor: const Color(0xfffaf2e6),
                  displayColor: const Color(0xfffaf2e6),
                ),
                colorScheme: theme.colorScheme.copyWith(
                  onSurface: const Color(0xfffaf2e6),
                  onSurfaceVariant: const Color(0xffe9ded0),
                  primary: const Color(0xffdfb675),
                  onPrimary: const Color(0xff211606),
                  outline: const Color(0xffeee0cc),
                ),
              )
            : theme;
        return Theme(
          data: heroTheme,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: ColoredBox(color: theme.colorScheme.surface),
              ),
              if (image != null)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: animateArtwork
                        ? AnimatedSwitcher(
                            duration: ArchiveMotion.duration(
                              context,
                              ArchiveMotion.component,
                            ),
                            switchInCurve: ArchiveMotion.enter,
                            layoutBuilder: (current, previous) => Stack(
                              fit: StackFit.expand,
                              children: [...previous, ?current],
                            ),
                            child: KeyedSubtree(
                              key: ValueKey(path),
                              child: image,
                            ),
                          )
                        : image,
                  ),
                ),
              if (cinematic)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xc7100d0b),
                          Color(0x00100d0b),
                          Color(0xe8100d0b),
                          Color(0xff100d0b),
                        ],
                        stops: [0, .30, .67, 1],
                      ),
                    ),
                  ),
                ),
              if (cinematic && box.maxWidth > 700)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0x66100d0b), Color(0x00100d0b)],
                        stops: [0, .75],
                      ),
                    ),
                  ),
                ),

              Builder(
                builder: (context) => ArchiveWidth(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: ArchiveLayout.gutter(context),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: cinematic
                            ? (box.maxWidth * (featured ? .52 : .49)).clamp(
                                350.0,
                                492.0,
                              )
                            : 0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: cinematic
                                ? (featured ? 156 : 132)
                                : (header == null ? 24 : 62),
                          ),
                          content(context, cinematic),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (header != null)
                Positioned(top: 4, left: 12, right: 12, child: header!),
            ],
          ),
        );
      }

      if (url == null) return frame(null);
      return Image.network(
        url,
        fit: BoxFit.cover,
        alignment: box.maxWidth < 600
            ? const Alignment(0, -.12)
            : const Alignment(0, -.34),
        frameBuilder: (context, child, frameNumber, synchronous) =>
            frameNumber == null && !synchronous
            ? (animateArtwork
                  ? frame(child, loading: true)
                  : frame(null, loading: true))
            : frame(child),
        errorBuilder: (context, error, stack) => frame(null),
      );
    },
  );
}
