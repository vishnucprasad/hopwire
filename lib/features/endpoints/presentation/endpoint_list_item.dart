import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/shared/widgets/method_text.dart';

/// One row of the endpoint list. Click to select; right-click or the "more"
/// button (shown on hover) opens Duplicate / Enable-Disable / Delete.
class EndpointListItem extends StatefulWidget {
  const EndpointListItem({
    super.key,
    required this.endpoint,
    required this.selected,
    required this.onTap,
    required this.onDuplicate,
    required this.onToggleEnabled,
    required this.onDelete,
    this.dirty = false,
  });

  final EndpointSummary endpoint;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onToggleEnabled;
  final VoidCallback onDelete;

  /// The endpoint has unsaved edits in its editor.
  final bool dirty;

  @override
  State<EndpointListItem> createState() => _EndpointListItemState();
}

class _EndpointListItemState extends State<EndpointListItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final ep = widget.endpoint;

    // "Create product", "Delete product · Disabled", or just "Disabled".
    final subtitle = [
      if (ep.name.isNotEmpty) ep.name,
      if (!ep.enabled) 'Disabled',
    ].join(' · ');

    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.copy_outlined, size: 16),
          onPressed: widget.onDuplicate,
          child: const Text('Duplicate Endpoint'),
        ),
        MenuItemButton(
          leadingIcon: Icon(
            ep.enabled
                ? Icons.pause_circle_outline
                : Icons.play_circle_outline,
            size: 16,
          ),
          onPressed: widget.onToggleEnabled,
          child: Text(ep.enabled ? 'Disable Endpoint' : 'Enable Endpoint'),
        ),
        const Divider(),
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline, size: 16),
          onPressed: widget.onDelete,
          child: const Text('Delete Endpoint'),
        ),
      ],
      builder: (context, controller, _) {
        final showMore = _hovered || controller.isOpen;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onSecondaryTapDown: (d) =>
                controller.open(position: d.localPosition),
            child: AnimatedContainer(
              duration: AppMotion.stateChange,
              curve: AppMotion.stateChangeCurve,
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: widget.selected
                    ? cs.primaryContainer.withValues(alpha: 0.4)
                    : (_hovered ? h.elevated : Colors.transparent),
                border: Border(
                  // Constant 2px so content doesn't shift when selected.
                  left: BorderSide(
                    width: 2,
                    color: widget.selected ? cs.primary : Colors.transparent,
                  ),
                  bottom: BorderSide(color: h.border),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MethodBadge(ep.method.label, bordered: true, width: 56),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          ep.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.monoSm.copyWith(
                            color: ep.enabled
                                ? cs.onSurface
                                : cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      if (widget.dirty) ...[
                        Tooltip(
                          message: 'Unsaved changes',
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: h.warning,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                      ],
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Center(
                          child: showMore
                              ? InkWell(
                                  borderRadius: AppRadius.rSm,
                                  onTap: () => controller.isOpen
                                      ? controller.close()
                                      : controller.open(),
                                  child: Icon(
                                    Icons.more_horiz,
                                    size: 16,
                                    color: h.onSurfaceMuted,
                                  ),
                                )
                              : Tooltip(
                                  message: ep.enabled ? 'Enabled' : 'Disabled',
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: ep.enabled
                                          ? h.live
                                          : h.borderStrong,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (subtitle.isNotEmpty)
                    Padding(
                      // 56px badge + 8px gap, so it lines up under the path.
                      padding: const EdgeInsets.only(
                        left: 64,
                        top: AppSpacing.s4,
                      ),
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: h.onSurfaceMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
