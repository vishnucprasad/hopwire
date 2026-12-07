import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/utils/http_status.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';

/// Colored status text for tables: `200 OK`, `401 Unauth`, `500 Error`.
/// 2xx success · 4xx warning · 5xx error (strictly semantic, never decorative).
class StatusText extends StatelessWidget {
  const StatusText(this.code, {super.key, this.short = true});

  final int code;

  /// Use compact wording ("Unauth", "Error") as in dense tables.
  final bool short;

  @override
  Widget build(BuildContext context) {
    return Text(
      HttpStatus.label(code, short: short),
      style: AppTypography.monoXs.copyWith(
        color: context.hopwire.statusColor(code),
      ),
    );
  }
}

/// Bordered variant, for inspectors and response summaries.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.code, {super.key, this.short = false});

  final int code;
  final bool short;

  @override
  Widget build(BuildContext context) {
    return AppBadge(
      HttpStatus.label(code, short: short),
      color: context.hopwire.statusColor(code),
    );
  }
}
