import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';

/// Section title with an optional count badge and a compact secondary
/// action button on the right ("+ Add Parameter").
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
    final tt = Theme.of(context).textTheme;

    return Row(
      children: [
        Text(title, style: tt.titleSmall),
        if (count != null) ...[
          const SizedBox(width: AppSpacing.s8),
          AppBadge('$count'),
        ],
        const Spacer(),
        if (actionLabel != null)
          OutlinedButton.icon(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 24),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
              textStyle: tt.labelSmall,
            ),
            icon: const Icon(Icons.add, size: 14),
            label: Text(actionLabel!),
          ),
      ],
    );
  }
}
