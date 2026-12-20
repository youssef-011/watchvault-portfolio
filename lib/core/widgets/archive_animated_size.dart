import 'package:flutter/material.dart';

import '../theme/archive_motion.dart';

class ArchiveAnimatedSize extends StatelessWidget {
  const ArchiveAnimatedSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      alignment: AlignmentDirectional.topStart,
      duration: ArchiveMotion.component,
      curve: ArchiveMotion.enter,
      child: child,
    );
  }
}
