import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/auth_section.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/key_value_items_editor.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/json_code_editor.dart';

/// "Request" tab: what an incoming request is expected to look like.
/// Query parameters, headers and an optional JSON body.
class RequestTab extends ConsumerStatefulWidget {
  const RequestTab({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  ConsumerState<RequestTab> createState() => _RequestTabState();
}

class _RequestTabState extends ConsumerState<RequestTab> {
  /// Whether the body section shows the JSON editor. Kept here instead of
  /// being derived from the text, because clearing the editor would
  /// otherwise make it disappear while the user is typing.
  late bool _jsonMode;

  /// The body this widget last wrote to the draft. If the draft differs
  /// from it, something else changed it (Discard, a save) and we re-derive
  /// the mode.
  late String _lastPushedBody;

  /// JSON text parked while the user looks at "None", so switching back
  /// restores it.
  String _rememberedJson = '';

  Endpoint get _draft => widget.editor.draft;

  EndpointEditor get _notifier =>
      ref.read(endpointEditorProvider(_draft.id).notifier);

  @override
  void initState() {
    super.initState();
    _lastPushedBody = _draft.expectedRequestBody;
    _jsonMode = _lastPushedBody.trim().isNotEmpty;
  }

  @override
  void didUpdateWidget(RequestTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_draft.expectedRequestBody != _lastPushedBody) {
      _lastPushedBody = _draft.expectedRequestBody;
      _jsonMode = _lastPushedBody.trim().isNotEmpty;
    }
  }

  void _pushBody(String body) {
    _lastPushedBody = body;
    _notifier.edit((d) => d.copyWith(expectedRequestBody: body));
  }

  void _setJsonMode(bool json) {
    if (json == _jsonMode) return;
    if (json) {
      _pushBody(_rememberedJson.trim().isNotEmpty ? _rememberedJson : '{}');
    } else {
      _rememberedJson = _draft.expectedRequestBody;
      _pushBody('');
    }
    setState(() => _jsonMode = json);
  }

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthSection(editor: widget.editor),
          const SizedBox(height: AppSpacing.s24),
          KeyValueItemsEditor(
            title: 'Query Parameters',
            addLabel: 'Add Parameter',
            valueLabel: 'Example Value',
            showDescription: true,
            showCount: true,
            valueColor: h.live,
            emptyMessage: 'No query parameters expected for this route.',
            items: _draft.queryParams,
            onChanged: (items) =>
                _notifier.edit((d) => d.copyWith(queryParams: items)),
          ),
          const SizedBox(height: AppSpacing.s24),
          KeyValueItemsEditor(
            title: 'Request Headers',
            addLabel: 'Add Header',
            valueLabel: 'Expected Value',
            showDescription: true,
            showCount: true,
            valueColor: h.live,
            emptyMessage: 'No request headers required for this route.',
            items: _draft.requestHeaders,
            onChanged: (items) =>
                _notifier.edit((d) => d.copyWith(requestHeaders: items)),
          ),
          const SizedBox(height: AppSpacing.s24),
          _bodySection(context),
        ],
      ),
    );
  }

  Widget _bodySection(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Request Body Expectations', style: tt.titleSmall),
            const SizedBox(width: AppSpacing.s8),
            AppBadge(
              _jsonMode
                  ? 'application/json'
                  : 'None (${_draft.method.label})',
            ),
            const Spacer(),
            DropdownMenu<bool>(
              key: ValueKey('body-mode-$_jsonMode'),
              width: 180,
              initialSelection: _jsonMode,
              requestFocusOnTap: false,
              textStyle: AppTypography.monoSm.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              dropdownMenuEntries: const [
                DropdownMenuEntry(value: false, label: 'None'),
                DropdownMenuEntry(value: true, label: 'application/json'),
              ],
              onSelected: (json) {
                if (json != null) _setJsonMode(json);
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        if (_jsonMode)
          JsonCodeEditor(
            label: 'Expected Request Body',
            value: _draft.expectedRequestBody,
            minHeight: 160,
            maxHeight: 360,
            onChanged: _pushBody,
          )
        else
          Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: h.sidebar,
              borderRadius: AppRadius.rMd,
              border: Border.all(color: h.border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: h.onSurfaceMuted),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    '${_draft.method.label} requests match on path, query '
                    'parameters and headers. Choose application/json to '
                    'validate an incoming payload.',
                    style: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
