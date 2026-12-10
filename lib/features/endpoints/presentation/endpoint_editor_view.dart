import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_header.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_tab_provider.dart';
import 'package:hopwire/features/endpoints/presentation/request_tab.dart';
import 'package:hopwire/features/endpoints/presentation/response_tab.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenarios_tab.dart';
import 'package:hopwire/shared/widgets/app_tab_bar.dart';

/// The editor for one endpoint: header, Response / Request / Scenarios tabs
/// and the active tab's body. Ctrl+S (⌘S on macOS) saves.
class EndpointEditorView extends ConsumerWidget {
  const EndpointEditorView({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpointId = editor.draft.id;
    final tab = ref.watch(endpointEditorTabProvider);

    final scenarios = switch (ref.watch(scenarioSummariesProvider(endpointId))) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final dirtyScenarios = ref.watch(dirtyScenariosProvider);
    final hasUnsavedScenario =
        scenarios?.any((s) => dirtyScenarios.contains(s.id)) ?? false;

    final tabs = [
      'Response',
      'Request',
      [
        'Scenarios',
        if (scenarios != null) '(${scenarios.length})',
        if (hasUnsavedScenario) '•',
      ].join(' '),
    ];

    void save() => ref.read(endpointEditorProvider(endpointId).notifier).save();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): save,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EndpointEditorHeader(editor: editor),
          AppTabBar(
            tabs: tabs,
            selectedIndex: tab,
            onChanged: (i) =>
                ref.read(endpointEditorTabProvider.notifier).select(i),
          ),
          Expanded(
            child: switch (tab) {
              kResponseTabIndex => ResponseTab(editor: editor),
              kRequestTabIndex => RequestTab(editor: editor),
              _ => ScenariosTab(editor: editor),
            },
          ),
        ],
      ),
    );
  }
}
