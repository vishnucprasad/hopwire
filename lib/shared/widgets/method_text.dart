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

/// Method in a small badge.
///
/// Default: tinted background (emphasis, e.g. the editor header).
/// [bordered]: elevated fill + 1px border with colored text, as in the
/// endpoint list. Give [width] (56 fits DELETE) to center-align a column
/// of badges.
class MethodBadge extends StatelessWidget {
  const MethodBadge(
    this.method, {
    super.key,
    this.bordered = false,
    this.width,
  });

  final String method;
  final bool bordered;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      width: width,
      alignment: width == null ? null : Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bordered ? h.elevated : h.methodBackground(method),
        borderRadius: AppRadius.rSm,
        border: bordered ? Border.all(color: h.border) : null,
      ),
      child: Text(
        method.toUpperCase(),
        textAlign: TextAlign.center,
        style: AppTypography.monoXs.copyWith(color: h.methodColor(method)),
      ),
    );
  }
}
