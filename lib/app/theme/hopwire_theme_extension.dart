import 'package:flutter/material.dart';

import 'app_colors.dart';

// Usage: `context.hopwire.border`, `context.hopwire.methodColor('GET')`.
@immutable
class HopwireThemeExtension extends ThemeExtension<HopwireThemeExtension> {
  const HopwireThemeExtension({
    required this.sidebar,
    required this.elevated,
    required this.input,
    required this.border,
    required this.borderStrong,
    required this.onSurfaceMuted,
    required this.live,
    required this.success,
    required this.warning,
    required this.danger,
    required this.methodGet,
    required this.methodPost,
    required this.methodPut,
    required this.methodPatch,
    required this.methodDelete,
  });

  final Color sidebar;
  final Color elevated;
  final Color input;
  final Color border;
  final Color borderStrong;
  final Color onSurfaceMuted;

  // Running-server dot / live indicators (teal).
  final Color live;
  final Color success;
  final Color warning;
  final Color danger;

  final Color methodGet;
  final Color methodPost;
  final Color methodPut;
  final Color methodPatch;
  final Color methodDelete;

  static const dark = HopwireThemeExtension(
    sidebar: AppColors.darkSurfaceSidebar,
    elevated: AppColors.darkSurfaceElevated,
    input: AppColors.darkSurfaceInput,
    border: AppColors.darkBorder,
    borderStrong: AppColors.darkBorderStrong,
    onSurfaceMuted: AppColors.darkOnSurfaceMuted,
    live: AppColors.secondaryAccent,
    success: AppColors.success,
    warning: AppColors.warning,
    danger: AppColors.errorStatus,
    methodGet: AppColors.methodGet,
    methodPost: AppColors.methodPost,
    methodPut: AppColors.methodPut,
    methodPatch: AppColors.methodPatch,
    methodDelete: AppColors.methodDelete,
  );

  static const light = HopwireThemeExtension(
    sidebar: AppColors.lightSurfaceSidebar,
    elevated: AppColors.lightSurfaceElevated,
    input: AppColors.lightSurfaceInput,
    border: AppColors.lightBorder,
    borderStrong: AppColors.lightBorderStrong,
    onSurfaceMuted: AppColors.lightOnSurfaceMuted,
    live: AppColors.lightSecondary,
    success: AppColors.lightSuccess,
    warning: AppColors.lightWarning,
    danger: AppColors.lightError,
    methodGet: AppColors.lightMethodGet,
    methodPost: AppColors.lightMethodPost,
    methodPut: AppColors.lightMethodPut,
    methodPatch: AppColors.lightMethodPatch,
    methodDelete: AppColors.lightMethodDelete,
  );

  // Helpers

  // Foreground color for an HTTP method badge.
  Color methodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return methodGet;
      case 'POST':
        return methodPost;
      case 'PUT':
        return methodPut;
      case 'PATCH':
        return methodPatch;
      case 'DELETE':
        return methodDelete;
      default:
        return onSurfaceMuted;
    }
  }

  // Tinted background for a method badge.
  Color methodBackground(String method) =>
      methodColor(method).withValues(alpha: 0.14);

  // 2xx success, 4xx warning, 5xx danger, everything else muted.
  Color statusColor(int statusCode) {
    if (statusCode >= 200 && statusCode < 300) return success;
    if (statusCode >= 400 && statusCode < 500) return warning;
    if (statusCode >= 500) return danger;
    return onSurfaceMuted;
  }

  Color statusBackground(int statusCode) =>
      statusColor(statusCode).withValues(alpha: 0.14);

  //  ThemeExtension plumbing

  @override
  HopwireThemeExtension copyWith({
    Color? sidebar,
    Color? elevated,
    Color? input,
    Color? border,
    Color? borderStrong,
    Color? onSurfaceMuted,
    Color? live,
    Color? success,
    Color? warning,
    Color? danger,
    Color? methodGet,
    Color? methodPost,
    Color? methodPut,
    Color? methodPatch,
    Color? methodDelete,
  }) {
    return HopwireThemeExtension(
      sidebar: sidebar ?? this.sidebar,
      elevated: elevated ?? this.elevated,
      input: input ?? this.input,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      live: live ?? this.live,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      methodGet: methodGet ?? this.methodGet,
      methodPost: methodPost ?? this.methodPost,
      methodPut: methodPut ?? this.methodPut,
      methodPatch: methodPatch ?? this.methodPatch,
      methodDelete: methodDelete ?? this.methodDelete,
    );
  }

  @override
  HopwireThemeExtension lerp(
    covariant ThemeExtension<HopwireThemeExtension>? other,
    double t,
  ) {
    if (other is! HopwireThemeExtension) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return HopwireThemeExtension(
      sidebar: l(sidebar, other.sidebar),
      elevated: l(elevated, other.elevated),
      input: l(input, other.input),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      onSurfaceMuted: l(onSurfaceMuted, other.onSurfaceMuted),
      live: l(live, other.live),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      methodGet: l(methodGet, other.methodGet),
      methodPost: l(methodPost, other.methodPost),
      methodPut: l(methodPut, other.methodPut),
      methodPatch: l(methodPatch, other.methodPatch),
      methodDelete: l(methodDelete, other.methodDelete),
    );
  }
}

extension HopwireThemeContext on BuildContext {
  HopwireThemeExtension get hopwire =>
      Theme.of(this).extension<HopwireThemeExtension>()!;
}
