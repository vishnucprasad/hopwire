import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/theme/app_component_themes.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

/// 48px header: "workspace / view" breadcrumb on the left; local server
/// status pill and Start/Stop button on the right.
class AppHeader extends ConsumerWidget {
  const AppHeader({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final workspaceName = switch (ref.watch(currentWorkspaceProvider)) {
      AsyncData(:final value) => value.name,
      _ => '',
    };
    final muted = tt.bodySmall?.copyWith(color: h.onSurfaceMuted);

    return Container(
      height: AppLayout.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
      decoration: BoxDecoration(
        color: h.sidebar,
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          Text(workspaceName, style: muted),
          const SizedBox(width: AppSpacing.s8),
          Text('/', style: muted),
          const SizedBox(width: AppSpacing.s8),
          Text(destination.label, style: tt.titleSmall),
          const Spacer(),
          const ServerStatusPill(),
          const SizedBox(width: AppSpacing.s12),
          const ServerToggleButton(),
        ],
      ),
    );
  }
}

/// `● Running  http://127.0.0.1:8080  ⧉`
class ServerStatusPill extends ConsumerWidget {
  const ServerStatusPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final status = ref.watch(serverRuntimeProvider).status;
    final baseUrl = ref.watch(serverBaseUrlProvider);

    final color = switch (status) {
      ServerStatus.running => h.live,
      ServerStatus.starting => h.warning,
      ServerStatus.error => h.danger,
      ServerStatus.stopped => h.onSurfaceMuted,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: h.elevated,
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
          Text(
            baseUrl,
            style: AppTypography.monoSm
                .copyWith(color: Theme.of(context).colorScheme.onSurface),
          ),
          const SizedBox(width: AppSpacing.s8),
          Tooltip(
            message: 'Copy Base URL',
            child: InkWell(
              borderRadius: AppRadius.rSm,
              onTap: () => Clipboard.setData(ClipboardData(text: baseUrl)),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.content_copy,
                  size: 14,
                  color: h.onSurfaceMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Running → red-text "Stop Server"; otherwise → primary "Start Server".
class ServerToggleButton extends ConsumerWidget {
  const ServerToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final status = ref.watch(serverRuntimeProvider).status;
    final isRunning = status == ServerStatus.running;
    final label = Theme.of(context).textTheme.labelSmall;

    void toggle() => ref.read(serverRuntimeProvider.notifier).toggle();
    final onPressed = status == ServerStatus.starting ? null : toggle;

    if (isRunning) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        style: AppComponentThemes.dangerOutlined(cs, h),
        icon: const Icon(Icons.stop, size: 14),
        label: Text('Stop Server', style: label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.play_arrow, size: 14),
      label: Text('Start Server', style: label),
    );
  }
}
