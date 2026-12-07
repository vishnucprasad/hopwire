import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// Plain colored HTTP method (`GET`, `POST`...) as used in tables and lists.
/// Pass [width] to align paths that follow it (DELETE is the widest method;
/// ~56px fits it at mono-xs).
class MethodText extends StatelessWidget {
  const MethodText(this.method, {super.key, this.width});

  final String method;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      method.toUpperCase(),
      style: AppTypography.monoXs.copyWith(
        color: context.hopwire.methodColor(method),
      ),
    );
    return width == null ? text : SizedBox(width: width, child: text);
  }
}

/// Method with a tinted background, for places that need more emphasis
/// than plain text (e.g. the endpoint editor header).
class MethodBadge extends StatelessWidget {
  const MethodBadge(this.method, {super.key});

  final String method;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: h.methodBackground(method),
        borderRadius: AppRadius.rSm,
      ),
      child: Text(
        method.toUpperCase(),
        style: AppTypography.monoXs.copyWith(color: h.methodColor(method)),
      ),
    );
  }
}
