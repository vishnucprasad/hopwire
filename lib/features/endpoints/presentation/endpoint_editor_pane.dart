import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_view.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';

/// Right pane of the Endpoints screen: the editor for the selected
/// endpoint, or an empty state when there is none.
class EndpointEditorPane extends ConsumerWidget {
  const EndpointEditorPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(effectiveSelectedEndpointIdProvider);

    if (selectedId == null) {
      return const _Message(
        icon: Icons.alt_route,
        title: 'No endpoint selected',
        subtitle: 'Select an endpoint from the list or create a new one.',
      );
    }

    return switch (ref.watch(endpointEditorProvider(selectedId))) {
      AsyncData(:final value) => EndpointEditorView(
          // New State per endpoint, so the tab resets to Response.
          key: ValueKey(selectedId),
          editor: value,
        ),
      AsyncError(:final error) => _Message(
          icon: Icons.error_outline,
          title: 'Could not open this endpoint',
          subtitle: '$error',
        ),
      _ => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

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
