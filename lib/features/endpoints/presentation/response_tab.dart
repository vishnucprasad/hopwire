import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/utils/http_status.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/key_value_items_editor.dart';
import 'package:hopwire/shared/widgets/json_code_editor.dart';

/// "Response" tab: status code, simulated delay, content type, JSON body
/// and response headers. Everything edits the draft; Save Changes persists.
class ResponseTab extends ConsumerStatefulWidget {
  const ResponseTab({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  ConsumerState<ResponseTab> createState() => _ResponseTabState();
}

class _ResponseTabState extends ConsumerState<ResponseTab> {
  late final TextEditingController _delay;

  Endpoint get _draft => widget.editor.draft;

  EndpointEditor get _notifier =>
      ref.read(endpointEditorProvider(_draft.id).notifier);

  @override
  void initState() {
    super.initState();
    _delay = TextEditingController(text: '${_draft.delayMs}');
  }

  @override
  void didUpdateWidget(ResponseTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An empty box counts as 0, so don't rewrite it to "0" while the user
    // is mid-edit. Only sync when the draft really differs (Discard).
    if ((int.tryParse(_delay.text) ?? 0) != _draft.delayMs) {
      _delay.text = '${_draft.delayMs}';
    }
  }

  @override
  void dispose() {
    _delay.dispose();
    super.dispose();
  }

  Widget _labeled(BuildContext context, String label, Widget child) {
    final h = context.hopwire;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: h.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.s4),
        child,
      ],
    );
  }

  Widget _statusField(BuildContext context) {
    final h = context.hopwire;
    // Keep an unusual saved code selectable by adding it to the list.
    final codes = {...HttpStatus.common, _draft.statusCode}.toList()..sort();

    return DropdownMenu<int>(
      // DropdownMenu reads initialSelection once; a new key follows Discard.
      key: ValueKey('${_draft.id}-${_draft.statusCode}'),
      expandedInsets: EdgeInsets.zero,
      initialSelection: _draft.statusCode,
      requestFocusOnTap: false,
      menuHeight: 320,
      textStyle: AppTypography.monoSm.copyWith(
        color: h.statusColor(_draft.statusCode),
      ),
      dropdownMenuEntries: [
        for (final code in codes)
          DropdownMenuEntry(
            value: code,
            label: HttpStatus.label(code),
            style: ButtonStyle(
              textStyle: const WidgetStatePropertyAll(AppTypography.monoSm),
              foregroundColor: WidgetStatePropertyAll(h.statusColor(code)),
            ),
          ),
      ],
      onSelected: (code) {
        if (code != null) _notifier.edit((d) => d.copyWith(statusCode: code));
      },
    );
  }

  Widget _delayField(BuildContext context) {
    final error = EndpointRules.validateDelay(_draft.delayMs);
    return TextField(
      controller: _delay,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      style: AppTypography.monoSm.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(errorText: error, errorMaxLines: 2),
      onChanged: (v) =>
          _notifier.edit((d) => d.copyWith(delayMs: int.tryParse(v) ?? 0)),
    );
  }

  Widget _contentTypeField(BuildContext context) {
    final h = context.hopwire;
    return TextFormField(
      // Fixed at application/json for now, as in the design.
      key: ValueKey(_draft.contentType),
      initialValue: _draft.contentType,
      readOnly: true,
      style: AppTypography.monoSm.copyWith(color: h.onSurfaceMuted),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final status = _labeled(context, 'HTTP Status Code', _statusField(context));
              final delay = _labeled(context, 'Simulated Delay (ms)', _delayField(context));
              final type = _labeled(context, 'Content-Type', _contentTypeField(context));

              if (constraints.maxWidth < 640) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    status,
                    const SizedBox(height: AppSpacing.s16),
                    delay,
                    const SizedBox(height: AppSpacing.s16),
                    type,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: status),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(child: delay),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(child: type),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.s24),
          JsonCodeEditor(
            label: 'JSON Response Body',
            value: _draft.responseBody,
            minHeight: 240,
            maxHeight: 520,
            onChanged: (v) =>
                _notifier.edit((d) => d.copyWith(responseBody: v)),
          ),
          const SizedBox(height: AppSpacing.s24),
          KeyValueItemsEditor(
            title: 'Response Headers',
            addLabel: 'Add Header',
            emptyMessage: 'No response headers configured.',
            items: _draft.responseHeaders,
            onChanged: (items) =>
                _notifier.edit((d) => d.copyWith(responseHeaders: items)),
          ),
        ],
      ),
    );
  }
}
