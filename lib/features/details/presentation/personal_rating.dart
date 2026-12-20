import 'package:flutter/material.dart';

import '../../../core/theme/archive_motion.dart';

/// Uses Flutter's native range semantics and keyboard actions. The stars
/// mirror the existing half-step Slider value, including during a drag.
class PersonalRating extends StatelessWidget {
  const PersonalRating({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
    this.focusNode,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = SliderTheme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: SizedBox(
          height: 52,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var index = 0; index < 5; index++)
                        Expanded(
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: ArchiveMotion.duration(
                                context,
                                ArchiveMotion.micro,
                              ),
                              child: Icon(
                                value >= index + 1
                                    ? Icons.star_rounded
                                    : value > index
                                    ? Icons.star_half_rounded
                                    : Icons.star_outline_rounded,
                                key: ValueKey((value - index).clamp(0, 1)),
                                color: value > index
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliderTheme(
                data: theme.copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  disabledActiveTrackColor: Colors.transparent,
                  disabledInactiveTrackColor: Colors.transparent,
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                  thumbShape: SliderComponentShape.noThumb,
                  overlayColor: colors.primary.withValues(alpha: .22),
                  showValueIndicator: ShowValueIndicator.never,
                ),
                child: Slider(
                  key: const ValueKey('personal-rating'),
                  focusNode: focusNode,
                  padding: EdgeInsets.zero,
                  value: value,
                  min: 0,
                  max: 5,
                  divisions: 10,
                  semanticFormatterCallback: (value) => value == 0
                      ? 'Personal rating, unrated'
                      : 'Personal rating, ${value.toStringAsFixed(1)} out of 5',
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
