import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

const double mediaCardGridSpacing = AppSpacing.md;

double mediaCardHeight(
  BuildContext context,
  double width, {
  bool managing = false,
}) {
  final theme = Theme.of(context);
  final title = _lineHeight(context, theme.textTheme.titleSmall!);
  final metadata = _lineHeight(context, theme.textTheme.bodySmall!);
  final footer = managing
      ? (metadata * 4).clamp(48.0, double.infinity)
      : metadata * (MediaQuery.textScalerOf(context).scale(14) > 19 ? 2 : 1);
  return width * 1.5 + AppSpacing.sm + title * 2 + metadata * 2 + footer + 4;
}

SliverGridDelegateWithFixedCrossAxisCount mediaCardGridDelegate(
  BuildContext context,
  double contentWidth, {
  bool managing = false,
}) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  final minimum = scale > 1.4 ? 205 : 128;
  final preferred = contentWidth < 420 ? minimum : 158 * scale;
  final count =
      ((contentWidth + mediaCardGridSpacing) /
              (preferred + mediaCardGridSpacing))
          .floor()
          .clamp(1, 6);
  final width = (contentWidth - mediaCardGridSpacing * (count - 1)) / count;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: count,
    crossAxisSpacing: mediaCardGridSpacing,
    mainAxisSpacing: AppSpacing.sm,
    mainAxisExtent: mediaCardHeight(context, width, managing: managing),
  );
}

double _lineHeight(BuildContext context, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: 'Ag', style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}
