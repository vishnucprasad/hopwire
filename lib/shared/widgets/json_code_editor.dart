import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/utils/json_highlighter.dart';
import 'package:hopwire/shared/widgets/bare_input_decoration.dart';

/// JSON editor with a line-number gutter, live syntax highlighting,
/// Tab-to-indent, Format / Copy actions and an inline validation message.
///
/// Set [readOnly] for viewing payloads (history inspector, runner response):
/// same look, selectable text, no Format button.
///
/// Controlled by [value] / [onChanged]. Lines never wrap: long lines scroll
/// horizontally so the gutter always lines up.
class JsonCodeEditor extends StatefulWidget {
  const JsonCodeEditor({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
    this.readOnly = false,
    this.showToolbar = true,
    this.indentSize = 2,
    this.fontSize = 12,
    this.minHeight = 160,
    this.maxHeight,
  });

  final String value;
  final ValueChanged<String>? onChanged;

  /// Title shown at the left of the toolbar ("JSON Response Body").
  final String? label;
  final bool readOnly;
  final bool showToolbar;

  /// Spaces used by Tab and Format JSON (settings: 2 or 4).
  final int indentSize;

  /// Settings: 12, 13 or 14.
  final double fontSize;
  final double minHeight;
  final double? maxHeight;

  @override
  State<JsonCodeEditor> createState() => _JsonCodeEditorState();
}

class _JsonCodeEditorState extends State<JsonCodeEditor> {
  late final _HighlightingController _controller;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _controller = _HighlightingController(text: widget.value);
  }

  @override
  void didUpdateWidget(JsonCodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      final offset =
          math.max(0, math.min(_controller.selection.baseOffset, widget.value.length));
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: offset),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────

  void _setText(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged?.call(text);
  }

  void _format() {
    try {
      final decoded = jsonDecode(_controller.text);
      _setText(JsonEncoder.withIndent(' ' * widget.indentSize).convert(decoded));
    } on FormatException {
      // Invalid JSON: the validation message under the editor explains why.
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _copied = false);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (widget.readOnly) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final isTab = event.logicalKey == LogicalKeyboardKey.tab;
    if (isTab && !HardwareKeyboard.instance.isShiftPressed) {
      final sel = _controller.selection;
      if (!sel.isValid) return KeyEventResult.ignored;
      final indent = ' ' * widget.indentSize;
      final text = _controller.text.replaceRange(sel.start, sel.end, indent);
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: sel.start + indent.length),
      );
      widget.onChanged?.call(text);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String? _validationError() {
    final text = _controller.text;
    if (text.trim().isEmpty) return null;
    try {
      jsonDecode(text);
      return null;
    } on FormatException catch (e) {
      final offset = e.offset;
      if (offset == null) return 'Invalid JSON';
      final line =
          text.substring(0, math.min(offset, text.length)).split('\n').length;
      return 'Invalid JSON · line $line';
    }
  }

  // ── Build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = context.hopwire;

    _controller.colors = JsonSyntaxColors(
      key: cs.primary,
      string: h.live,
      number: h.warning,
      literal: h.success,
    );

    final base = AppTypography.monoSm.copyWith(
      fontSize: widget.fontSize,
      height: 1.5,
      color: cs.onSurface,
    );
    final strut = StrutStyle.fromTextStyle(base, forceStrutHeight: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showToolbar) ...[
          _toolbar(context),
          const SizedBox(height: AppSpacing.s8),
        ],
        Container(
          clipBehavior: Clip.antiAlias,
          constraints: BoxConstraints(
            minHeight: widget.minHeight,
            maxHeight: widget.maxHeight ?? double.infinity,
          ),
          decoration: BoxDecoration(
            color: h.input,
            borderRadius: AppRadius.rMd,
            border: Border.all(color: h.border),
          ),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _editorBody(context, base, strut),
          ),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final error = _validationError();
            if (error == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 14, color: h.warning),
                  const SizedBox(width: AppSpacing.s4),
                  Text(
                    error,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: h.warning),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _toolbar(BuildContext context) {
    final h = context.hopwire;
    final label = Theme.of(context).textTheme.labelSmall;
    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 24),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      textStyle: label,
    );

    return Row(
      children: [
        if (widget.label != null)
          Text(widget.label!, style: label?.copyWith(color: h.onSurfaceMuted)),
        const Spacer(),
        if (!widget.readOnly) ...[
          OutlinedButton(
            style: buttonStyle,
            onPressed: _format,
            child: const Text('Format JSON'),
          ),
          const SizedBox(width: AppSpacing.s8),
        ],
        OutlinedButton(
          style: buttonStyle,
          onPressed: _copy,
          child: Text(_copied ? 'Copied' : 'Copy'),
        ),
      ],
    );
  }

  Widget _editorBody(BuildContext context, TextStyle base, StrutStyle strut) {
    final h = context.hopwire;
    final text = _controller.text;
    const pad = AppSpacing.s12;

    final lines = '\n'.allMatches(text).length + 1;
    final gutterText = List.generate(lines, (i) => '${i + 1}').join('\n');
    final longest = text.split('\n').fold<int>(0, (m, l) => math.max(m, l.length));
    final contentWidth = longest * widget.fontSize * 0.6 + pad * 2 + 4;
    final lineHeight = widget.fontSize * 1.5;
    final fillLines = math.max(
      lines,
      ((widget.minHeight - pad * 2) / lineHeight).ceil(),
    );

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(minHeight: widget.minHeight),
            padding: const EdgeInsets.all(pad),
            decoration: BoxDecoration(
              color: h.sidebar,
              border: Border(right: BorderSide(color: h.border)),
            ),
            child: Text(
              gutterText,
              textAlign: TextAlign.right,
              strutStyle: strut,
              style: base.copyWith(color: h.onSurfaceMuted),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = math.max(constraints.maxWidth, contentWidth);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Padding(
                      padding: const EdgeInsets.all(pad),
                      child: Focus(
                        onKeyEvent: _onKey,
                        child: TextField(
                          controller: _controller,
                          readOnly: widget.readOnly,
                          maxLines: null,
                          minLines: fillLines,
                          style: base,
                          strutStyle: strut,
                          keyboardType: TextInputType.multiline,
                          autocorrect: false,
                          enableSuggestions: false,
                          smartDashesType: SmartDashesType.disabled,
                          smartQuotesType: SmartQuotesType.disabled,
                          decoration: bareInputDecoration(),
                          onChanged: widget.onChanged,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Read-only convenience wrapper.
class JsonCodeView extends StatelessWidget {
  const JsonCodeView({
    super.key,
    required this.source,
    this.label,
    this.fontSize = 12,
    this.minHeight = 120,
    this.maxHeight,
  });

  final String source;
  final String? label;
  final double fontSize;
  final double minHeight;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    return JsonCodeEditor(
      value: source,
      readOnly: true,
      label: label,
      fontSize: fontSize,
      minHeight: minHeight,
      maxHeight: maxHeight,
    );
  }
}

/// Paints JSON tokens in color while keeping the text identical to the
/// controller's value (required for correct caret and selection behavior).
class _HighlightingController extends TextEditingController {
  _HighlightingController({super.text});

  JsonSyntaxColors? colors;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final c = colors;
    if (c == null) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    return TextSpan(style: style, children: JsonHighlighter.spans(text, c));
  }
}
