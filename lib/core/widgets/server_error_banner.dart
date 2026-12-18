import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';

/// Strip under the header shown when the server failed to start, with the
/// reason ("Port 8080 is already in use...") and a Retry button.
class ServerErrorBanner extends ConsumerWidget {
  const ServerErrorBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final server = ref.watch(serverRuntimeProvider);
    if (server.status != ServerStatus.error) return const SizedBox.shrink();

    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final notifier = ref.read(serverRuntimeProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s24,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: h.danger.withValues(alpha: 0.10),
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: h.danger),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              server.error ?? 'The server could not be started.',
              style: tt.bodySmall?.copyWith(color: h.danger),
            ),
          ),
          TextButton(
            onPressed: notifier.start,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8,
                vertical: 2,
              ),
              textStyle: tt.labelSmall,
            ),
            child: const Text('Retry'),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: notifier.dismissError,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}
