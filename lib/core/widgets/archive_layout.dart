import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/archive_motion.dart';

abstract final class ArchiveLayout {
  static const railBreakpoint = 720.0;
  static const contentWidth = 1160.0;
  static const utilityWidth = 520.0;

  static double gutter(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1024) return AppSpacing.xxl;
    if (width >= railBreakpoint) return AppSpacing.xl;
    return AppSpacing.lg;
  }

  static Duration transition(BuildContext context) =>
      ArchiveMotion.duration(context, ArchiveMotion.component);
}

class ArchiveWidth extends StatelessWidget {
  const ArchiveWidth({
    super.key,
    required this.child,
    this.maxWidth = ArchiveLayout.contentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class UtilityPage extends StatelessWidget {
  const UtilityPage({super.key, required this.child, this.physics});

  final Widget child;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      physics: physics,
      padding: EdgeInsets.fromLTRB(
        ArchiveLayout.gutter(context),
        AppSpacing.xl,
        ArchiveLayout.gutter(context),
        AppSpacing.xxl,
      ),
      child: ArchiveWidth(maxWidth: ArchiveLayout.utilityWidth, child: child),
    ),
  );
}
