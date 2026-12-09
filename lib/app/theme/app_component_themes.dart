import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'app_typography.dart';
import 'hopwire_theme_extension.dart';

/// Per-component Material themes: compact, 1px borders, no shadows except on
/// floating surfaces (menus, tooltips, dialogs).
///
/// Tip: tabs are 46px tall by default. For the compact look use
/// `Tab(height: 36, text: '...')`.
abstract final class AppComponentThemes {
  // ── Shared helpers ─────────────────────────────────────────────────

  static const _controlShape = RoundedRectangleBorder(
    borderRadius: AppRadius.rBase,
  );

  static WidgetStateProperty<Color?> _hoverOverlay(Color base) {
    return WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.pressed)) {
        return base.withValues(alpha: 0.14);
      }
      if (states.contains(WidgetState.hovered)) {
        return base.withValues(alpha: 0.08);
      }
      if (states.contains(WidgetState.focused)) {
        return base.withValues(alpha: 0.10);
      }
      return null;
    });
  }

  static ButtonStyle _baseButton() {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(0, AppLayout.controlHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      ),
      shape: const WidgetStatePropertyAll(_controlShape),
      textStyle: const WidgetStatePropertyAll(AppTypography.labelLg),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      animationDuration: AppMotion.stateChange,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  static OutlineInputBorder _outline(Color color) => OutlineInputBorder(
        borderRadius: AppRadius.rBase,
        borderSide: BorderSide(color: color),
      );

  // ── Buttons ────────────────────────────────────────────────────────

  static FilledButtonThemeData filledButton(ColorScheme cs) {
    return FilledButtonThemeData(
      style: _baseButton().copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.disabled)
                ? cs.onSurface.withValues(alpha: 0.12)
                : cs.primary),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.disabled)
                ? cs.onSurface.withValues(alpha: 0.38)
                : cs.onPrimary),
        overlayColor: _hoverOverlay(cs.onPrimary),
      ),
    );
  }

  static OutlinedButtonThemeData outlinedButton(
      ColorScheme cs, HopwireThemeExtension h) {
    return OutlinedButtonThemeData(
      style: _baseButton().copyWith(
        // Secondary buttons in the design: elevated fill + 1px border that
        // strengthens on hover (no overlay tint).
        backgroundColor: WidgetStatePropertyAll(h.elevated),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.disabled)
                ? cs.onSurface.withValues(alpha: 0.38)
                : cs.onSurface),
        side: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.focused)) {
            return BorderSide(color: cs.primary);
          }
          if (s.contains(WidgetState.hovered)) {
            return BorderSide(color: h.borderStrong);
          }
          return BorderSide(color: h.border);
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }

  /// Destructive secondary button (e.g. "Stop Server"): error text, border
  /// turns error-colored on hover.
  static ButtonStyle dangerOutlined(ColorScheme cs, HopwireThemeExtension h) {
    return _baseButton().copyWith(
      backgroundColor: WidgetStatePropertyAll(h.elevated),
      foregroundColor: WidgetStatePropertyAll(cs.error),
      side: WidgetStateProperty.resolveWith((s) => BorderSide(
            color: s.contains(WidgetState.hovered) ? cs.error : h.border,
          )),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }

  static TextButtonThemeData textButton(ColorScheme cs) {
    return TextButtonThemeData(
      style: _baseButton().copyWith(
        backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.disabled)
                ? cs.onSurface.withValues(alpha: 0.38)
                : cs.primary),
        overlayColor: _hoverOverlay(cs.primary),
      ),
    );
  }

  static IconButtonThemeData iconButton(
      ColorScheme cs, HopwireThemeExtension h) {
    return IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(
          Size.square(AppLayout.iconButtonSize),
        ),
        fixedSize: const WidgetStatePropertyAll(
          Size.square(AppLayout.iconButtonSize),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.s4)),
        iconSize: const WidgetStatePropertyAll(16),
        shape: const WidgetStatePropertyAll(_controlShape),
        splashFactory: NoSplash.splashFactory,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        foregroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) {
            return cs.onSurface.withValues(alpha: 0.38);
          }
          return s.contains(WidgetState.hovered)
              ? cs.onSurface
              : h.onSurfaceMuted;
        }),
        overlayColor: _hoverOverlay(cs.onSurface),
      ),
    );
  }

  // ── Inputs ─────────────────────────────────────────────────────────

  static InputDecorationTheme inputDecoration(
      ColorScheme cs, HopwireThemeExtension h) {
    return InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: h.input,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      hintStyle: AppTypography.bodyMd.copyWith(color: h.onSurfaceMuted),
      labelStyle: AppTypography.bodySm.copyWith(color: h.onSurfaceMuted),
      floatingLabelStyle: AppTypography.bodySm.copyWith(color: cs.primary),
      helperStyle: AppTypography.bodySm.copyWith(color: h.onSurfaceMuted),
      errorStyle: AppTypography.bodySm.copyWith(color: cs.error),
      prefixIconColor: h.onSurfaceMuted,
      suffixIconColor: h.onSurfaceMuted,
      prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      border: _outline(h.border),
      enabledBorder: _outline(h.border),
      disabledBorder: _outline(h.border.withValues(alpha: 0.5)),
      focusedBorder: _outline(cs.primary),
      errorBorder: _outline(cs.error),
      focusedErrorBorder: _outline(cs.error),
    );
  }

  static TextSelectionThemeData textSelection(ColorScheme cs) {
    return TextSelectionThemeData(
      cursorColor: cs.primary,
      selectionColor: cs.primary.withValues(alpha: 0.30),
      selectionHandleColor: cs.primary,
    );
  }

  static SwitchThemeData switchTheme(ColorScheme cs, HopwireThemeExtension h) {
    return SwitchThemeData(
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? cs.onPrimary : h.onSurfaceMuted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cs.primary : h.input),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected)
              ? Colors.transparent
              : h.borderStrong),
      trackOutlineWidth: const WidgetStatePropertyAll(1),
    );
  }

  static CheckboxThemeData checkbox(ColorScheme cs, HopwireThemeExtension h) {
    return CheckboxThemeData(
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      overlayColor: _hoverOverlay(cs.primary),
      splashRadius: 14,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.rSm),
      side: BorderSide(color: h.borderStrong, width: 1.5),
      checkColor: WidgetStatePropertyAll(cs.onPrimary),
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? cs.primary : Colors.transparent),
    );
  }

  // ── Navigation / structure ─────────────────────────────────────────

  static TabBarThemeData tabBar(ColorScheme cs, HopwireThemeExtension h) {
    return TabBarThemeData(
      tabAlignment: TabAlignment.start,
      indicatorSize: TabBarIndicatorSize.label,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: cs.primary, width: 2),
      ),
      dividerColor: h.border,
      dividerHeight: 1,
      labelColor: cs.onSurface,
      unselectedLabelColor: h.onSurfaceMuted,
      labelStyle: AppTypography.labelLg,
      unselectedLabelStyle: AppTypography.labelLg,
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      splashFactory: NoSplash.splashFactory,
      overlayColor: _hoverOverlay(cs.onSurface),
    );
  }

  static ListTileThemeData listTile(ColorScheme cs, HopwireThemeExtension h) {
    return ListTileThemeData(
      dense: true,
      shape: _controlShape,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      minVerticalPadding: 0,
      minLeadingWidth: 20,
      horizontalTitleGap: AppSpacing.s8,
      iconColor: h.onSurfaceMuted,
      textColor: cs.onSurface,
      selectedColor: cs.primary,
      selectedTileColor: cs.primaryContainer,
      titleTextStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
      subtitleTextStyle: AppTypography.bodySm.copyWith(color: h.onSurfaceMuted),
    );
  }

  static DividerThemeData divider(HopwireThemeExtension h) =>
      DividerThemeData(color: h.border, thickness: 1, space: 1);

  // ── Surfaces ───────────────────────────────────────────────────────

  static CardThemeData card(HopwireThemeExtension h) {
    return CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      // Mockups: panels sit on the sidebar tone; `elevated` is reserved for
      // table headers, hover rows and secondary controls.
      color: h.sidebar,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rMd,
        side: BorderSide(color: h.border),
      ),
    );
  }

  static DialogThemeData dialog(ColorScheme cs, HopwireThemeExtension h) {
    return DialogThemeData(
      backgroundColor: h.elevated,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rLg,
        side: BorderSide(color: h.borderStrong),
      ),
      titleTextStyle: AppTypography.headlineMd.copyWith(color: cs.onSurface),
      contentTextStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
    );
  }

  static PopupMenuThemeData popupMenu(ColorScheme cs, HopwireThemeExtension h) {
    return PopupMenuThemeData(
      color: h.elevated,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rMd,
        side: BorderSide(color: h.borderStrong),
      ),
      textStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
    );
  }

  static MenuThemeData menu(HopwireThemeExtension h) {
    return MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(h.elevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        shadowColor:
            WidgetStatePropertyAll(Colors.black.withValues(alpha: 0.35)),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.s4)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: AppRadius.rMd,
          side: BorderSide(color: h.borderStrong),
        )),
      ),
    );
  }

  static MenuButtonThemeData menuButton(ColorScheme cs) {
    return MenuButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 32)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        ),
        shape: const WidgetStatePropertyAll(_controlShape),
        textStyle: const WidgetStatePropertyAll(AppTypography.bodyMd),
        foregroundColor: WidgetStatePropertyAll(cs.onSurface),
        overlayColor: _hoverOverlay(cs.onSurface),
      ),
    );
  }

  static DropdownMenuThemeData dropdownMenu(
      ColorScheme cs, HopwireThemeExtension h) {
    return DropdownMenuThemeData(
      textStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(h.elevated),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        shadowColor:
            WidgetStatePropertyAll(Colors.black.withValues(alpha: 0.35)),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.s4)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: AppRadius.rMd,
          side: BorderSide(color: h.borderStrong),
        )),
      ),
    );
  }

  static TooltipThemeData tooltip(ColorScheme cs, HopwireThemeExtension h) {
    return TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      textStyle: AppTypography.bodySm.copyWith(color: cs.onSurface),
      decoration: BoxDecoration(
        color: h.elevated,
        borderRadius: AppRadius.rBase,
        border: Border.all(color: h.borderStrong),
      ),
    );
  }

  static SnackBarThemeData snackBar(ColorScheme cs, HopwireThemeExtension h) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: h.elevated,
      elevation: 4,
      contentTextStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
      actionTextColor: cs.primary,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rMd,
        side: BorderSide(color: h.borderStrong),
      ),
    );
  }

  // ── Data ───────────────────────────────────────────────────────────

  static DataTableThemeData dataTable(ColorScheme cs, HopwireThemeExtension h) {
    return DataTableThemeData(
      headingRowHeight: 32,
      dataRowMinHeight: 32,
      dataRowMaxHeight: 36,
      horizontalMargin: AppSpacing.s12,
      columnSpacing: AppSpacing.s24,
      dividerThickness: 1,
      headingRowColor: WidgetStatePropertyAll(h.sidebar),
      headingTextStyle:
          AppTypography.labelSm.copyWith(color: h.onSurfaceMuted),
      dataTextStyle: AppTypography.bodyMd.copyWith(color: cs.onSurface),
      dataRowColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.selected)) {
          return cs.primary.withValues(alpha: 0.12);
        }
        if (s.contains(WidgetState.hovered)) return h.elevated;
        return null;
      }),
    );
  }

  static ScrollbarThemeData scrollbar(HopwireThemeExtension h) {
    return ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      crossAxisMargin: 2,
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.hovered) ? h.onSurfaceMuted : h.borderStrong),
    );
  }

  static ProgressIndicatorThemeData progress(
      ColorScheme cs, HopwireThemeExtension h) {
    return ProgressIndicatorThemeData(
      color: cs.primary,
      linearTrackColor: h.input,
      linearMinHeight: 2,
    );
  }
}
