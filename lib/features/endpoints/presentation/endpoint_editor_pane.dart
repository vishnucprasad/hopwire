import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';

/// Right pane of the Endpoints screen.
///
/// PLACEHOLDER: step 3 replaces the body with the real editor (header
/// controls, Response / Request / Scenarios tabs). The empty state stays.
class EndpointEditorPane extends ConsumerWidget {
  const EndpointEditorPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final selectedId = ref.watch(effectiveSelectedEndpointIdProvider);

    final EndpointSummary? selected = switch (ref.watch(endpointSummariesProvider)) {
      AsyncData(:final value) =>
        value.where((e) => e.id == selectedId).firstOrNull,
      _ => null,
    };

    final IconData icon;
    final String title;
    final String subtitle;
    if (selected == null) {
      icon = Icons.alt_route;
      title = 'No endpoint selected';
      subtitle = 'Select an endpoint from the list or create a new one.';
    } else {
      icon = Icons.edit_note;
      title = selected.displayName;
      subtitle = 'The endpoint editor arrives in the next step.';
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: h.onSurfaceMuted),
            const SizedBox(height: AppSpacing.s12),
            Text(title, style: tt.titleMedium),
            const SizedBox(height: AppSpacing.s4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: h.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}
