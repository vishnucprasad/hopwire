import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const uiFamily = 'Inter';
  static const monoFamily = 'JetBrainsMono';

  static const _tabular = [FontFeature.tabularFigures()];

  // UI (Inter)
  static const headlineLg = TextStyle(
    fontFamily: uiFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 28 / 20,
    letterSpacing: -0.3,
  );
  static const headlineMd = TextStyle(
    fontFamily: uiFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 24 / 16,
    letterSpacing: -0.2,
  );
  static const titleSm = TextStyle(
    fontFamily: uiFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    letterSpacing: -0.1,
  );
  static const bodyMd = TextStyle(
    fontFamily: uiFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 20 / 13,
    letterSpacing: 0,
  );
  static const bodySm = TextStyle(
    fontFamily: uiFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 18 / 12,
    letterSpacing: 0,
  );
  static const labelLg = TextStyle(
    fontFamily: uiFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    letterSpacing: 0,
  );
  static const labelSm = TextStyle(
    fontFamily: uiFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 16 / 11,
    letterSpacing: 0.2,
  );

  // Technical (JetBrains Mono, tabular figures)
  // No color on purpose: they inherit from DefaultTextStyle / Text.
  static const monoMd = TextStyle(
    fontFamily: monoFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 20 / 13,
    letterSpacing: 0,
    fontFeatures: _tabular,
  );
  static const monoSm = TextStyle(
    fontFamily: monoFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 18 / 12,
    letterSpacing: 0,
    fontFeatures: _tabular,
  );
  static const monoXs = TextStyle(
    fontFamily: monoFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 16 / 11,
    letterSpacing: 0.3,
    fontFeatures: _tabular,
  );

  // Adds tabular figures to any style (metrics, timestamps, table columns).
  static TextStyle tabular(TextStyle s) => s.copyWith(fontFeatures: _tabular);

  // Maps the spec's roles onto Material's TextTheme slots:
  // headline-lg → headlineSmall   title-sm → titleSmall
  // headline-md → titleLarge/Medium   body-md → bodyLarge/Medium
  // body-sm → bodySmall   label-lg → labelLarge/Medium   label-sm → labelSmall
  static TextTheme textTheme(Color color) {
    return const TextTheme(
      headlineMedium: headlineLg,
      headlineSmall: headlineLg,
      titleLarge: headlineMd,
      titleMedium: headlineMd,
      titleSmall: titleSm,
      bodyLarge: bodyMd,
      bodyMedium: bodyMd,
      bodySmall: bodySm,
      labelLarge: labelLg,
      labelMedium: labelLg,
      labelSmall: labelSm,
    ).apply(bodyColor: color, displayColor: color);
  }
}
