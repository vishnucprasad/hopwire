import 'package:flutter/material.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// Stand-in for screens that haven't been built yet.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(destination.icon, size: 32, color: h.onSurfaceMuted),
            const SizedBox(height: AppSpacing.s12),
            Text(destination.label, style: tt.titleMedium),
            const SizedBox(height: AppSpacing.s4),
            Text(
              destination.description,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: h.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}
