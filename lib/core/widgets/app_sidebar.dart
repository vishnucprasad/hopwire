import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hopwire/app/config/app_config.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// 248px fixed sidebar: identity, workspace selector, quick search,
/// primary navigation, and Settings pinned to the bottom.
class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key, required this.current});

  final AppDestination current;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final primary = AppDestination.values.where((d) => !d.isPinnedBottom);

    return Container(
      width: AppLayout.sidebarWidth,
      decoration: BoxDecoration(
        color: h.sidebar,
        border: Border(right: BorderSide(color: h.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Identity(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Column(
              children: [
                // TODO(phase-2): open workspace switcher.
                const _ControlTile(
                  icon: Icons.folder_outlined,
                  label: AppConfig.defaultWorkspaceName,
                  trailing: Icon(Icons.unfold_more, size: 16),
                ),
                const SizedBox(height: AppSpacing.s8),
                // TODO: open command palette.
                _ControlTile(
                  icon: Icons.search,
                  label: 'Search',
                  trailing: _Kbd(
                    '⌘K',
                    color: h.onSurfaceMuted,
                    border: h.border,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              children: [
                for (final d in primary)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: _NavItem(destination: d, selected: d == current),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: _NavItem(
              destination: AppDestination.settings,
              selected: current == AppDestination.settings,
            ),
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    return Container(
      height: AppLayout.headerHeight, // aligns with the app header
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: AppRadius.rBase,
            ),
            child: Icon(Icons.bolt, size: 16, color: cs.primary),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text(
            AppConfig.appName,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

/// Bordered, input-styled row used for the workspace selector and search.
class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Material(
      color: h.input,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.rBase,
        side: BorderSide(color: h.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.rBase,
        child: SizedBox(
          height: AppLayout.controlHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            child: Row(
              children: [
                Icon(icon, size: 16, color: h.onSurfaceMuted),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: h.onSurfaceMuted),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Kbd extends StatelessWidget {
  const _Kbd(this.text, {required this.color, required this.border});

  final String text;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4 + 2,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadius.rSm,
        border: Border.all(color: border),
      ),
      child: Text(text, style: AppTypography.monoXs.copyWith(color: color)),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.selected});

  final AppDestination destination;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final textStyle = Theme.of(context).textTheme.labelLarge;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: AppRadius.rBase,
        onTap: () => context.go(destination.path),
        child: AnimatedContainer(
          duration: AppMotion.stateChange,
          curve: AppMotion.stateChangeCurve,
          height: AppLayout.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
          decoration: BoxDecoration(
            color: selected ? cs.primaryContainer : Colors.transparent,
            borderRadius: AppRadius.rBase,
          ),
          child: Row(
            children: [
              Icon(
                destination.icon,
                size: 16,
                color: selected ? cs.primary : h.onSurfaceMuted,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle?.copyWith(
                    color: selected ? cs.onSurface : h.onSurfaceMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
