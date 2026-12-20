import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const displayFamily = 'Space Grotesk';
  static const interfaceFamily = 'Manrope';

  static TextTheme from(TextTheme base) {
    final styles = _tokens(base.apply(fontFamily: interfaceFamily));
    TextStyle? heading(TextStyle? style) => style?.copyWith(
      fontFamily: displayFamily,
      fontFamilyFallback: const [interfaceFamily, 'sans-serif'],
    );
    TextStyle? body(TextStyle? style) =>
        style?.copyWith(fontFamilyFallback: const ['sans-serif']);
    return styles.copyWith(
      displayLarge: heading(styles.displayLarge),
      displayMedium: heading(styles.displayMedium),
      displaySmall: heading(styles.displaySmall),
      headlineLarge: heading(styles.headlineLarge),
      headlineMedium: heading(styles.headlineMedium),
      headlineSmall: heading(styles.headlineSmall),
      titleLarge: heading(styles.titleLarge),
      titleMedium: body(styles.titleMedium),
      titleSmall: body(styles.titleSmall),
      bodyLarge: body(styles.bodyLarge),
      bodyMedium: body(styles.bodyMedium),
      bodySmall: body(styles.bodySmall),
      labelLarge: body(styles.labelLarge),
      labelMedium: body(styles.labelMedium),
      labelSmall: body(styles.labelSmall),
    );
  }

  static TextTheme _tokens(TextTheme base) => base.copyWith(
    displaySmall: base.displaySmall?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.08,
    ),
    titleLarge: base.titleLarge?.copyWith(
      fontSize: 21,
      height: 1.18,
      letterSpacing: -0.48,
      fontWeight: FontWeight.w700,
    ),
    headlineLarge: base.headlineLarge?.copyWith(
      fontSize: 32,
      height: 38 / 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.55,
    ),
    headlineSmall: base.headlineSmall?.copyWith(
      fontSize: 24,
      height: 30 / 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
    ),
    titleMedium: base.titleMedium?.copyWith(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: base.titleSmall?.copyWith(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
    bodySmall: base.bodySmall?.copyWith(fontSize: 12, height: 1.5),
    labelLarge: base.labelLarge?.copyWith(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    ),
  );
}
