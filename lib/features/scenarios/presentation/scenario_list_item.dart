import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/status_badge.dart';

/// One row of the "Configured scenarios" list: name, Active badge, status
/// code and delay. Click to select; right-click or the hover "more" button
/// opens Activate / Duplicate / Delete.
class ScenarioListItem extends StatefulWidget {
  const ScenarioListItem({
    super.key,
    required this.scenario,
    required this.selected,
    required this.onTap,
    required this.onToggleActive,
    required this.onDuplicate,
    required this.onDelete,
    this.dirty = false,
  });

  final ScenarioSummary scenario;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggleActive;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  /// The scenario has unsaved edits in its editor.
  final bool dirty;

  @override
  State<ScenarioListItem> createState() => _ScenarioListItemState();
}

class _ScenarioListItemState extends State<ScenarioListItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final sc = widget.scenario;

    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: Icon(
            sc.isActive ? Icons.stop_circle_outlined : Icons.play_circle_outline,
            size: 16,
          ),
          onPressed: widget.onToggleActive,
          child: Text(sc.isActive ? 'Deactivate Scenario' : 'Activate Scenario'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.copy_outlined, size: 16),
          onPressed: widget.onDuplicate,
          child: const Text('Duplicate Scenario'),
        ),
        const Divider(),
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline, size: 16),
          onPressed: widget.onDelete,
          child: const Text('Delete Scenario'),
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
                      Expanded(
                        child: Text(
                          sc.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                      if (widget.dirty) ...[
                        const SizedBox(width: AppSpacing.s8),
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
                      ],
                      if (sc.isActive) ...[
                        const SizedBox(width: AppSpacing.s8),
                        AppBadge('Active', color: h.live),
                      ],
                      const SizedBox(width: AppSpacing.s8),
                      SizedBox(
                        width: 20,
                        height: 20,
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
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Row(
                    children: [
                      StatusText(sc.statusCode),
                      const SizedBox(width: AppSpacing.s12),
                      Text(
                        '${sc.delayMs} ms',
                        style: AppTypography.monoXs.copyWith(
                          color: h.onSurfaceMuted,
                        ),
                      ),
                    ],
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
