import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/config/app_config.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';

/// 48px header: breadcrumb on the left, local server status on the right.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;

    return Container(
      height: AppLayout.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      decoration: BoxDecoration(
        color: h.sidebar,
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          Text(
            AppConfig.defaultWorkspaceName,
            style: tt.bodyMedium?.copyWith(color: h.onSurfaceMuted),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
            child: Icon(Icons.chevron_right, size: 16, color: h.onSurfaceMuted),
          ),
          Text(destination.label, style: tt.titleSmall),
          const Spacer(),
          // Contextual per-screen action goes here in later phases.
          const ServerStatusChip(),
        ],
      ),
    );
  }
}

class ServerStatusChip extends ConsumerWidget {
  const ServerStatusChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final status = ref.watch(serverRuntimeProvider);
    final baseUrl = ref.watch(serverBaseUrlProvider);

    final color = switch (status) {
      ServerStatus.running => h.live,
      ServerStatus.starting => h.warning,
      ServerStatus.error => h.danger,
      ServerStatus.stopped => h.onSurfaceMuted,
    };
    final isRunning = status == ServerStatus.running;

    return Container(
      height: 28,
      padding: const EdgeInsets.only(left: AppSpacing.s12),
      decoration: BoxDecoration(
        color: h.input,
        borderRadius: AppRadius.rBase,
        border: Border.all(color: h.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text(
            status.label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: color),
          ),
          const SizedBox(width: AppSpacing.s8),
          Container(width: 1, height: 14, color: h.border),
          const SizedBox(width: AppSpacing.s4),
          Tooltip(
            message: 'Copy Base URL',
            child: InkWell(
              borderRadius: AppRadius.rSm,
              onTap: () => Clipboard.setData(ClipboardData(text: baseUrl)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s4,
                  vertical: AppSpacing.s4,
                ),
                child: Text(
                  baseUrl,
                  style:
                      AppTypography.monoSm.copyWith(color: h.onSurfaceMuted),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: isRunning ? 'Stop Server' : 'Start Server',
            onPressed: status == ServerStatus.starting
                ? null
                : () => ref.read(serverRuntimeProvider.notifier).toggle(),
            icon: Icon(
              isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}
