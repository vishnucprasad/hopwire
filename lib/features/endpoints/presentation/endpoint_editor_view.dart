import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_header.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/request_tab.dart';
import 'package:hopwire/features/endpoints/presentation/response_tab.dart';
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
  static const _tabs = ['Response', 'Request', 'Scenarios'];
  int _tab = 0;

  void _save() => ref
      .read(endpointEditorProvider(widget.editor.draft.id).notifier)
      .save();

  @override
  Widget build(BuildContext context) {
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
            tabs: _tabs,
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          Expanded(
            child: switch (_tab) {
              0 => ResponseTab(editor: widget.editor),
              1 => RequestTab(editor: widget.editor),
              _ => const _ComingSoon('Scenarios arrive in Phase 4.'),
            },
          ),
        ],
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.hopwire.onSurfaceMuted),
        ),
      ),
    );
  }
}
