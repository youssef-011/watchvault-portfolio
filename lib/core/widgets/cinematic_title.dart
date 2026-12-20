import 'package:flutter/material.dart';

/// Keeps a short final number with the preceding word when the pair fits.
class CinematicTitle extends StatelessWidget {
  const CinematicTitle(this.title, {super.key, this.maxLines, this.reserveFor});

  final String title;
  final int? maxLines;
  final Iterable<String>? reserveFor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = Theme.of(context).textTheme.displaySmall!;
      final size = (box.maxWidth * .125).clamp(28.0, 68.0);
      final responsive = style.copyWith(
        fontSize: size,
        letterSpacing: -size * .018,
      );
      final suffix = RegExp(r'(\S+) (\d{1,3})$').firstMatch(title);
      var text = title;
      if (suffix != null) {
        final pair = '${suffix[1]}\u00a0${suffix[2]}';
        final measure = TextPainter(
          text: TextSpan(text: pair, style: responsive),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        if (measure.width <= box.maxWidth) {
          text = title.replaceRange(suffix.start, suffix.end, pair);
        }
        measure.dispose();
      }
      final textDirection = Directionality.of(context);
      final scaler = MediaQuery.textScalerOf(context);
      var minimumHeight = 0.0;
      for (final candidate in reserveFor ?? const <String>[]) {
        final painter = TextPainter(
          text: TextSpan(
            text: candidate.replaceFirstMapped(
              RegExp(r'(\S+) (\d{1,3})$'),
              (match) => '${match[1]}\u00a0${match[2]}',
            ),
            style: responsive,
          ),
          textDirection: textDirection,
          textScaler: scaler,
          maxLines: maxLines,
        )..layout(maxWidth: box.maxWidth);
        if (painter.height > minimumHeight) minimumHeight = painter.height;
        painter.dispose();
      }
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: minimumHeight),
        child: Align(
          alignment: AlignmentDirectional.bottomStart,
          heightFactor: 1,
          child: Semantics(
            header: true,
            label: title,
            excludeSemantics: true,
            child: Text(
              text,
              style: responsive,
              maxLines: maxLines,
              overflow: maxLines == null ? null : TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    },
  );
}
