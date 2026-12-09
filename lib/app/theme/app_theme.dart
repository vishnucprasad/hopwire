import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_component_themes.dart';
import 'app_typography.dart';
import 'hopwire_theme_extension.dart';

/// Entry point for Hopwire's themes.
///
/// ```dart
/// MaterialApp.router(
///   theme: AppTheme.light,
///   darkTheme: AppTheme.dark,
///   themeMode: ThemeMode.dark, // dark-first; driven by settings later
/// );
/// ```
abstract final class AppTheme {
  static final ThemeData dark = _build(_darkScheme, HopwireThemeExtension.dark);
  static final ThemeData light =
      _build(_lightScheme, HopwireThemeExtension.light);

  // ── Color schemes ──────────────────────────────────────────────────

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    primaryContainer: AppColors.darkPrimaryContainer,
    onPrimaryContainer: AppColors.darkOnPrimaryContainer,
    secondary: AppColors.darkSecondary,
    onSecondary: AppColors.darkOnSecondary,
    secondaryContainer: AppColors.darkSecondaryContainer,
    onSecondaryContainer: AppColors.darkOnSecondaryContainer,
    error: AppColors.errorStatus,
    onError: AppColors.darkOnPrimary,
    errorContainer: AppColors.darkErrorContainer,
    onErrorContainer: AppColors.darkOnErrorContainer,
    surface: AppColors.darkSurface,
    onSurface: AppColors.darkOnSurface,
    onSurfaceVariant: AppColors.darkOnSurfaceMuted,
    outline: AppColors.darkBorderStrong,
    outlineVariant: AppColors.darkBorder,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: AppColors.darkSurface,
    surfaceContainerLow: AppColors.darkSurfaceSidebar,
    surfaceContainer: AppColors.darkSurfaceElevated,
    surfaceContainerHigh: AppColors.darkSurfaceElevated,
    surfaceContainerHighest: AppColors.darkSurfaceHighest,
    inverseSurface: AppColors.darkOnSurface,
    onInverseSurface: AppColors.darkSurface,
    inversePrimary: AppColors.lightPrimary,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    primaryContainer: AppColors.lightPrimaryContainer,
    onPrimaryContainer: AppColors.lightOnPrimaryContainer,
    secondary: AppColors.lightSecondary,
    onSecondary: AppColors.lightOnSecondary,
    secondaryContainer: AppColors.lightSecondaryContainer,
    onSecondaryContainer: AppColors.lightOnSecondaryContainer,
    error: AppColors.lightError,
    onError: Colors.white,
    errorContainer: AppColors.lightErrorContainer,
    onErrorContainer: AppColors.lightOnErrorContainer,
    surface: AppColors.lightSurface,
    onSurface: AppColors.lightOnSurface,
    onSurfaceVariant: AppColors.lightOnSurfaceMuted,
    outline: AppColors.lightBorderStrong,
    outlineVariant: AppColors.lightBorder,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: AppColors.lightSurfaceElevated,
    surfaceContainerLow: AppColors.lightSurfaceSidebar,
    surfaceContainer: AppColors.lightSurfaceElevated,
    surfaceContainerHigh: AppColors.lightSurfaceElevated,
    surfaceContainerHighest: AppColors.lightSurfaceInput,
    inverseSurface: AppColors.lightOnSurface,
    onInverseSurface: AppColors.lightSurface,
    inversePrimary: AppColors.darkPrimary,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  // ── Assembly ───────────────────────────────────────────────────────

  static ThemeData _build(ColorScheme cs, HopwireThemeExtension h) {
    return ThemeData(
      useMaterial3: true,
      brightness: cs.brightness,
      colorScheme: cs,
      fontFamily: AppTypography.uiFamily,
      textTheme: AppTypography.textTheme(cs.onSurface),
      scaffoldBackgroundColor: cs.surface,
      canvasColor: cs.surface,
      dividerColor: h.border,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: cs.onSurface.withValues(alpha: 0.05),
      focusColor: cs.onSurface.withValues(alpha: 0.08),
      iconTheme: IconThemeData(size: 16, color: h.onSurfaceMuted),
      extensions: [h],
      // components
      filledButtonTheme: AppComponentThemes.filledButton(cs),
      outlinedButtonTheme: AppComponentThemes.outlinedButton(cs, h),
      textButtonTheme: AppComponentThemes.textButton(cs),
      iconButtonTheme: AppComponentThemes.iconButton(cs, h),
      inputDecorationTheme: AppComponentThemes.inputDecoration(cs, h),
      textSelectionTheme: AppComponentThemes.textSelection(cs),
      switchTheme: AppComponentThemes.switchTheme(cs, h),
      checkboxTheme: AppComponentThemes.checkbox(cs, h),
      tabBarTheme: AppComponentThemes.tabBar(cs, h),
      listTileTheme: AppComponentThemes.listTile(cs, h),
      dividerTheme: AppComponentThemes.divider(h),
      cardTheme: AppComponentThemes.card(h),
      dialogTheme: AppComponentThemes.dialog(cs, h),
      popupMenuTheme: AppComponentThemes.popupMenu(cs, h),
      menuTheme: AppComponentThemes.menu(h),
      menuButtonTheme: AppComponentThemes.menuButton(cs),
      dropdownMenuTheme: AppComponentThemes.dropdownMenu(cs, h),
      tooltipTheme: AppComponentThemes.tooltip(cs, h),
      snackBarTheme: AppComponentThemes.snackBar(cs, h),
      dataTableTheme: AppComponentThemes.dataTable(cs, h),
      scrollbarTheme: AppComponentThemes.scrollbar(h),
      progressIndicatorTheme: AppComponentThemes.progress(cs, h),
    );
  }
}
