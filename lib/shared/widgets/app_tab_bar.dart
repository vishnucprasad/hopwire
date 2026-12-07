import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// Underline tabs (Response · Request · Scenarios (5)).
///
/// Controlled: the parent owns [selectedIndex] (typically in a Riverpod
/// provider), so no TabController is needed.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.s24,
      AppSpacing.s12,
      AppSpacing.s24,
      0,
    ),
    this.backgroundColor,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final EdgeInsetsGeometry padding;

  /// Defaults to the sidebar/chrome tone, as in the mockups.
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? h.sidebar,
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.s24),
              _TabItem(
                label: tabs[i],
                selected: i == selectedIndex,
                onTap: () => onChanged(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatefulWidget {
  const _TabItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabItem> createState() => _TabItemState();
}

class _TabItemState extends State<_TabItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;
    final active = widget.selected || _hovered;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: AppMotion.stateChange,
            curve: AppMotion.stateChangeCurve,
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: widget.selected ? cs.primary : Colors.transparent,
                ),
              ),
            ),
            child: Text(
              widget.label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: active ? cs.onSurface : h.onSurfaceMuted,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
