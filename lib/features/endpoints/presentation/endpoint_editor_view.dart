import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_header.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/request_tab.dart';
import 'package:hopwire/features/endpoints/presentation/response_tab.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenarios_tab.dart';
import 'package:hopwire/shared/widgets/app_tab_bar.dart';

/// The editor for one endpoint: header, Response / Request / Scenarios tabs
/// and the active tab's body. Ctrl+S (⌘S on macOS) saves.
class EndpointEditorView extends ConsumerStatefulWidget {
  const EndpointEditorView({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  ConsumerState<EndpointEditorView> createState() => _EndpointEditorViewState();
}

class _EndpointEditorViewState extends ConsumerState<EndpointEditorView> {
  int _tab = 0;

  void _save() => ref
      .read(endpointEditorProvider(widget.editor.draft.id).notifier)
      .save();

  @override
  Widget build(BuildContext context) {
    final scenarioCount =
        switch (ref.watch(scenarioSummariesProvider(widget.editor.draft.id))) {
      AsyncData(:final value) => value.length,
      _ => null,
    };
    final tabs = [
      'Response',
      'Request',
      scenarioCount == null ? 'Scenarios' : 'Scenarios ($scenarioCount)',
    ];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EndpointEditorHeader(editor: widget.editor),
          AppTabBar(
            tabs: tabs,
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          Expanded(
            child: switch (_tab) {
              0 => ResponseTab(editor: widget.editor),
              1 => RequestTab(editor: widget.editor),
              _ => ScenariosTab(editor: widget.editor),
            },
          ),
        ],
      ),
    );
  }
}
