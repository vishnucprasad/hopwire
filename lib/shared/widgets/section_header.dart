import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';

/// Small muted section title with an optional count badge and a primary
/// text action on the right ("+ Add Header").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.count,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final int? count;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final label = Theme.of(context).textTheme.labelSmall;

    return Row(
      children: [
        Text(title, style: label?.copyWith(color: h.onSurfaceMuted)),
        if (count != null) ...[
          const SizedBox(width: AppSpacing.s8),
          AppBadge('$count'),
        ],
        const Spacer(),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: 2,
              ),
              textStyle: label,
            ),
            child: Text('+ $actionLabel'),
          ),
      ],
    );
  }
}
