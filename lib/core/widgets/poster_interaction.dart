import 'package:flutter/material.dart';

import '../theme/archive_motion.dart';

class PosterInteraction extends StatefulWidget {
  const PosterInteraction({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<PosterInteraction> createState() => _PosterInteractionState();
}

class _PosterInteractionState extends State<PosterInteraction> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final duration = ArchiveMotion.duration(context, ArchiveMotion.micro);
    const radius = BorderRadius.all(Radius.circular(5));
    return AnimatedScale(
      duration: duration,
      curve: ArchiveMotion.enter,
      scale: duration == Duration.zero
          ? 1
          : _pressed
          ? ArchiveMotion.pressScale
          : _hovered
          ? ArchiveMotion.hoverScale
          : 1,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: _hovered && duration != Duration.zero
              ? const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 9,
                    offset: Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: radius,
                  onTap: widget.onTap,
                  onLongPress: widget.onLongPress,
                  onHover: (value) => setState(() => _hovered = value),
                  onFocusChange: (value) => setState(() => _focused = value),
                  onHighlightChanged: (value) =>
                      setState(() => _pressed = value),
                  hoverColor: colors.primary.withValues(alpha: .08),
                ),
              ),
              if (_focused)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: colors.primary, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
