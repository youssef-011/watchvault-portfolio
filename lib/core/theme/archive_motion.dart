import 'package:flutter/material.dart';

abstract final class ArchiveMotion {
  static const micro = Duration(milliseconds: 140);
  static const component = Duration(milliseconds: 220);
  static const page = Duration(milliseconds: 280);
  static const shared = Duration(milliseconds: 360);
  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const hoverScale = 1.025;
  static const pressScale = .982;

  static Duration duration(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;

  static AnimationStyle style(BuildContext context, Duration value) =>
      AnimationStyle(
        duration: duration(context, value),
        curve: enter,
        reverseDuration: duration(context, value),
        reverseCurve: exit,
      );
}
