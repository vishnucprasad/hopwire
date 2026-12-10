import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/utils/http_status.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart'
    show KeyValueItem;
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/endpoints/presentation/key_value_items_editor.dart';
import 'package:hopwire/shared/widgets/json_code_editor.dart';

/// The response definition shared by the endpoint's Response tab and by
/// scenarios: status code, simulated delay, content type, JSON body and
/// response headers. Controlled: it holds no data of its own, it reports
/// every change through the `on...Changed` callbacks.
class ResponseFields extends StatefulWidget {
  const ResponseFields({
    super.key,
    required this.resetKey,
    required this.statusCode,
    required this.delayMs,
    required this.contentType,
    required this.responseBody,
    required this.headers,
    required this.onStatusCodeChanged,
    required this.onDelayChanged,
    required this.onBodyChanged,
    required this.onHeadersChanged,
    this.bodyLabel = 'JSON Response Body',
    this.headersTitle = 'Response Headers',
    this.bodyMaxHeight = 520,
  });

  /// Identifies what is being edited (an endpoint or scenario id). Part of
  /// the status dropdown's key so it refreshes after Discard.
  final Object resetKey;

  final int statusCode;
  final int delayMs;
  final String contentType;
  final String responseBody;
  final List<KeyValueItem> headers;

  final ValueChanged<int> onStatusCodeChanged;
  final ValueChanged<int> onDelayChanged;
  final ValueChanged<String> onBodyChanged;
  final ValueChanged<List<KeyValueItem>> onHeadersChanged;

  final String bodyLabel;
  final String headersTitle;
  final double bodyMaxHeight;

  @override
  State<ResponseFields> createState() => _ResponseFieldsState();
}

class _ResponseFieldsState extends State<ResponseFields> {
  late final TextEditingController _delay;

  @override
  void initState() {
    super.initState();
    _delay = TextEditingController(text: '${widget.delayMs}');
  }

  @override
  void didUpdateWidget(ResponseFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An empty box counts as 0, so don't rewrite it to "0" while the user
    // is mid-edit. Only sync when the value really differs (Discard).
    if ((int.tryParse(_delay.text) ?? 0) != widget.delayMs) {
      _delay.text = '${widget.delayMs}';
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
    final codes = {...HttpStatus.common, widget.statusCode}.toList()..sort();

    return DropdownMenu<int>(
      // DropdownMenu reads initialSelection once; a new key follows Discard.
      key: ValueKey('${widget.resetKey}-${widget.statusCode}'),
      expandedInsets: EdgeInsets.zero,
      initialSelection: widget.statusCode,
      requestFocusOnTap: false,
      menuHeight: 320,
      textStyle: AppTypography.monoSm.copyWith(
        color: h.statusColor(widget.statusCode),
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
        if (code != null) widget.onStatusCodeChanged(code);
      },
    );
  }

  Widget _delayField(BuildContext context) {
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
      decoration: InputDecoration(
        errorText: EndpointRules.validateDelay(widget.delayMs),
        errorMaxLines: 2,
      ),
      onChanged: (v) => widget.onDelayChanged(int.tryParse(v) ?? 0),
    );
  }

  Widget _contentTypeField(BuildContext context) {
    final h = context.hopwire;
    return TextFormField(
      // Fixed at application/json for now, as in the design.
      key: ValueKey(widget.contentType),
      initialValue: widget.contentType,
      readOnly: true,
      style: AppTypography.monoSm.copyWith(color: h.onSurfaceMuted),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final status =
                _labeled(context, 'HTTP Status Code', _statusField(context));
            final delay =
                _labeled(context, 'Simulated Delay (ms)', _delayField(context));
            final type =
                _labeled(context, 'Content-Type', _contentTypeField(context));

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
          label: widget.bodyLabel,
          value: widget.responseBody,
          minHeight: 240,
          maxHeight: widget.bodyMaxHeight,
          onChanged: widget.onBodyChanged,
        ),
        const SizedBox(height: AppSpacing.s24),
        KeyValueItemsEditor(
          title: widget.headersTitle,
          addLabel: 'Add Header',
          emptyMessage: 'No response headers configured.',
          items: widget.headers,
          onChanged: widget.onHeadersChanged,
        ),
      ],
    );
  }
}
