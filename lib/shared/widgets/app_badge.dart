import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// Small bordered badge: elevated fill, 1px border, mono-xs text.
/// Used for counts (`6`), server state (`● Running`) and status codes.
class AppBadge extends StatelessWidget {
  const AppBadge(this.text, {super.key, this.color});

  final String text;

  /// Text color. Defaults to the muted foreground.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: h.elevated,
        borderRadius: AppRadius.rSm,
        border: Border.all(color: h.border),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.monoXs.copyWith(color: color ?? h.onSurfaceMuted),
      ),
    );
  }
}
