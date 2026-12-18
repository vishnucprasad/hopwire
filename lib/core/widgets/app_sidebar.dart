import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hopwire/app/config/app_config.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/widgets/hopwire_logo.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_actions.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

/// 248px fixed sidebar (layout follows the Stitch mockups):
/// brand row, workspace selector + quick jump, primary nav, Settings pinned
/// to the bottom. Sections are separated by 1px borders.
class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key, required this.current});

  final AppDestination current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final serverStatus = ref.watch(serverRuntimeProvider).status;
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
          const _BrandRow(),
          const _WorkspaceSection(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s8),
              children: [
                for (final d in primary)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: _NavItem(
                      destination: d,
                      selected: d == current,
                      // TODO(phase-3/7): endpoint count + history count badges.
                      trailing: d == AppDestination.server
                          ? _StatusDot(running: serverStatus == ServerStatus.running)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: h.border)),
            ),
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

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      height: AppLayout.headerHeight, // aligns with the app header
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          const HopwireLogo(size: 20),
          const SizedBox(width: AppSpacing.s8),
          Text(AppConfig.appName, style: Theme.of(context).textTheme.titleSmall),
          const Spacer(),
          Text(
            'v${AppConfig.version}',
            style: AppTypography.monoXs.copyWith(color: h.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceSection extends ConsumerWidget {
  const _WorkspaceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;

    final workspaces = switch (ref.watch(workspacesProvider)) {
      AsyncData(:final value) => value,
      _ => const <Workspace>[],
    };
    final current = switch (ref.watch(currentWorkspaceProvider)) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Column(
        children: [
          MenuAnchor(
            style: const MenuStyle(
              minimumSize: WidgetStatePropertyAll(Size(224, 0)),
            ),
            alignmentOffset: const Offset(0, AppSpacing.s4),
            menuChildren: [
              for (final w in workspaces)
                MenuItemButton(
                  leadingIcon: w.id == current?.id
                      ? const Icon(Icons.check, size: 16)
                      : const SizedBox(width: 16),
                  onPressed: () =>
                      ref.read(currentWorkspaceProvider.notifier).select(w),
                  child: Text(w.name),
                ),
              const Divider(),
              MenuItemButton(
                leadingIcon: const Icon(Icons.add, size: 16),
                onPressed: () => WorkspaceActions.create(context, ref),
                child: const Text('Create Workspace'),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.edit_outlined, size: 16),
                onPressed: current == null
                    ? null
                    : () => WorkspaceActions.rename(context, ref, current),
                child: const Text('Rename Workspace'),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.delete_outline, size: 16),
                // The last remaining workspace can't be deleted.
                onPressed: current == null || workspaces.length < 2
                    ? null
                    : () => WorkspaceActions.delete(context, ref, current),
                child: const Text('Delete Workspace'),
              ),
            ],
            builder: (context, controller, _) => _BorderedTile(
              background: h.elevated,
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      current?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.labelLarge,
                    ),
                  ),
                  Icon(Icons.unfold_more, size: 16, color: h.onSurfaceMuted),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          // TODO: open command palette (⌘K).
          _BorderedTile(
            background: h.input,
            child: Row(
              children: [
                Icon(Icons.search, size: 14, color: h.onSurfaceMuted),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    'Quick jump...',
                    style: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: h.elevated,
                    borderRadius: AppRadius.rSm,
                    border: Border.all(color: h.border),
                  ),
                  child: Text(
                    '⌘K',
                    style: AppTypography.monoXs.copyWith(color: h.onSurfaceMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bordered tile whose border strengthens on hover.
class _BorderedTile extends StatefulWidget {
  const _BorderedTile({
    required this.background,
    required this.child,
    this.onTap,
  });

  final Color background;
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_BorderedTile> createState() => _BorderedTileState();
}

class _BorderedTileState extends State<_BorderedTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppMotion.stateChange,
          curve: AppMotion.stateChangeCurve,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s8,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: widget.background,
            borderRadius: AppRadius.rBase,
            border: Border.all(color: _hovered ? h.borderStrong : h.border),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    this.trailing,
  });

  final AppDestination destination;
  final bool selected;
  final Widget? trailing;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final selected = widget.selected;

    final Color background = selected
        ? cs.primaryContainer
        : (_hovered ? h.elevated : Colors.transparent);
    final Color foreground = selected
        ? cs.onPrimaryContainer
        : (_hovered ? cs.onSurface : h.onSurfaceMuted);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go(widget.destination.path),
        child: AnimatedContainer(
          duration: AppMotion.stateChange,
          curve: AppMotion.stateChangeCurve,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s8,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadius.rBase,
          ),
          child: Row(
            children: [
              Icon(
                widget.destination.icon,
                size: 16,
                color: selected ? cs.primary : foreground,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  widget.destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: foreground),
                ),
              ),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Count badge shown at the right of a nav item (e.g. endpoints, history).
class NavCountBadge extends StatelessWidget {
  const NavCountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: h.elevated,
        borderRadius: AppRadius.rSm,
        border: Border.all(color: h.border),
      ),
      child: Text(
        '$count',
        style: AppTypography.monoXs.copyWith(color: h.onSurfaceMuted),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.running});

  final bool running;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: running ? h.live : h.onSurfaceMuted,
        shape: BoxShape.circle,
      ),
    );
  }
}
