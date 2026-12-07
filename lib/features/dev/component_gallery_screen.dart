import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/shared/providers/theme_mode_provider.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/app_tab_bar.dart';
import 'package:hopwire/shared/widgets/json_code_editor.dart';
import 'package:hopwire/shared/widgets/key_value_table.dart';
import 'package:hopwire/shared/widgets/method_text.dart';
import 'package:hopwire/shared/widgets/status_badge.dart';

// Debug-only playground for the shared components (route: /gallery).
// Delete this feature (and its route) once real screens use the components.
class ComponentGalleryScreen extends ConsumerStatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  ConsumerState<ComponentGalleryScreen> createState() =>
      _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState
    extends ConsumerState<ComponentGalleryScreen> {
  int _tab = 0;

  List<KeyValueRow> _headers = const [
    KeyValueRow(id: 'h1', key: 'Content-Type', value: 'application/json'),
    KeyValueRow(id: 'h2', key: 'Cache-Control', value: 'no-store'),
    KeyValueRow(
      id: 'h3',
      enabled: false,
      key: 'X-Debug',
      value: 'true',
      description: 'Disabled row',
    ),
  ];

  String _json = '''{
  "data": [
    {
      "id": "prod_89a",
      "name": "Keychron Q1 Pro",
      "price_cents": 19900,
      "in_stock": true,
      "discount": null
    }
  ],
  "meta": { "total": 24, "page": 1 }
}''';

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeControllerProvider);

    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tt.titleSmall),
          const SizedBox(height: AppSpacing.s12),
          child,
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: h.sidebar,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: AppLayout.headerHeight,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/overview'),
        ),
        title: Text('Component gallery', style: tt.titleSmall),
        actions: [
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(AppTypography.labelSm),
            ),
            segments: const [
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ],
            selected: {mode},
            onSelectionChanged: (s) =>
                ref.read(themeModeControllerProvider.notifier).set(s.first),
          ),
          const SizedBox(width: AppSpacing.s16),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: h.border),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              section(
                'Methods',
                Wrap(
                  spacing: AppSpacing.s24,
                  runSpacing: AppSpacing.s12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final m in ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MethodText(m),
                          const SizedBox(width: AppSpacing.s12),
                          MethodBadge(m),
                        ],
                      ),
                  ],
                ),
              ),
              section(
                'Status',
                Wrap(
                  spacing: AppSpacing.s16,
                  runSpacing: AppSpacing.s12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final c in [200, 201, 401, 404, 500]) ...[
                      StatusText(c),
                      StatusBadge(c),
                    ],
                    const AppBadge('6'),
                    AppBadge('● Running', color: h.live),
                  ],
                ),
              ),
              section(
                'Tabs',
                ClipRRect(
                  borderRadius: AppRadius.rMd,
                  child: AppTabBar(
                    tabs: const ['Response', 'Request', 'Scenarios (5)'],
                    selectedIndex: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
              ),
              section(
                'Key-value table',
                KeyValueTable(
                  title: 'Response Headers',
                  addLabel: 'Add Header',
                  showDescription: true,
                  showCount: true,
                  rows: _headers,
                  onChanged: (rows) => setState(() => _headers = rows),
                  emptyMessage: 'No headers configured.',
                ),
              ),
              section(
                'JSON editor',
                JsonCodeEditor(
                  label: 'JSON Response Body',
                  value: _json,
                  onChanged: (v) => setState(() => _json = v),
                ),
              ),
              section(
                'JSON viewer (read-only)',
                const JsonCodeView(
                  label: 'Request body',
                  source: '{ "email": "dev@hopwire.app", "retries": 3 }',
                  minHeight: 56,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
