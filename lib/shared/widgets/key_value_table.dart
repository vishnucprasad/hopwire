import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/shared/widgets/bare_input_decoration.dart';
import 'package:hopwire/shared/widgets/section_header.dart';

/// One editable row. Immutable; use [copyWith].
///
/// [id] must be stable and unique: it keys the row's text fields so edits
/// survive rebuilds. Use database ids for persisted rows, [KeyValueRow.blank]
/// for new ones.
@immutable
class KeyValueRow {
  const KeyValueRow({
    required this.id,
    this.enabled = true,
    this.key = '',
    this.value = '',
    this.description = '',
  });

  factory KeyValueRow.blank() => KeyValueRow(id: _nextId());

  final String id;
  final bool enabled;
  final String key;
  final String value;
  final String description;

  KeyValueRow copyWith({
    bool? enabled,
    String? key,
    String? value,
    String? description,
  }) {
    return KeyValueRow(
      id: id,
      enabled: enabled ?? this.enabled,
      key: key ?? this.key,
      value: value ?? this.value,
      description: description ?? this.description,
    );
  }

  static int _counter = 0;
  static String _nextId() =>
      'kv_${DateTime.now().microsecondsSinceEpoch}_${_counter++}';
}

/// Table used for query params, request headers and response headers.
///
/// Controlled: pass [rows] and handle [onChanged]. Set [readOnly] to display
/// rows without editing (e.g. a response headers viewer).
///
/// Note: text fields read their text only when first built, keyed by row id.
/// If you replace rows wholesale (e.g. switching endpoint), give the new
/// rows different ids.
class KeyValueTable extends StatelessWidget {
  const KeyValueTable({
    super.key,
    required this.rows,
    required this.onChanged,
    this.title,
    this.addLabel = 'Add',
    this.keyLabel = 'Key',
    this.valueLabel = 'Value',
    this.showEnable = true,
    this.showDescription = false,
    this.showCount = false,
    this.readOnly = false,
    this.emptyMessage = 'Nothing configured yet.',
    this.valueColor,
  });

  final List<KeyValueRow> rows;
  final ValueChanged<List<KeyValueRow>> onChanged;

  /// Optional section title above the table ("Request Headers").
  final String? title;

  /// Label for the add action: "+ Add Header" → pass `'Add Header'`.
  final String addLabel;
  final String keyLabel;
  final String valueLabel; // "Value", "Example Value", "Expected Value"
  final bool showEnable;
  final bool showDescription;
  final bool showCount;
  final bool readOnly;
  final String emptyMessage;

  /// Color for the value column (the mockups show example values in teal).
  final Color? valueColor;

  static const double _sideColumn = 40;

  void _add() => onChanged([...rows, KeyValueRow.blank()]);

  void _update(int index, KeyValueRow row) {
    final next = [...rows];
    next[index] = row;
    onChanged(next);
  }

  void _remove(int index) {
    final next = [...rows]..removeAt(index);
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;

    final panel = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: h.sidebar,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: h.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _headerRow(context),
          if (rows.isEmpty)
            _emptyState(context)
          else
            for (var i = 0; i < rows.length; i++)
              _dataRow(context, i, isLast: i == rows.length - 1),
        ],
      ),
    );

    if (title == null) return panel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title!,
          count: showCount ? rows.length : null,
          actionLabel: readOnly ? null : addLabel,
          onAction: _add,
        ),
        const SizedBox(height: AppSpacing.s8),
        panel,
      ],
    );
  }

  Widget _headerRow(BuildContext context) {
    final h = context.hopwire;
    final style = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: h.onSurfaceMuted);

    Widget cell(String text, int flex) => Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.cell,
              vertical: AppSpacing.s8,
            ),
            child: Text(text, style: style),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: h.elevated,
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          if (showEnable && !readOnly)
            SizedBox(
              width: _sideColumn,
              child: Center(child: Text('On', style: style)),
            ),
          cell(keyLabel, 3),
          cell(valueLabel, 4),
          if (showDescription) cell('Description', 4),
          if (!readOnly) const SizedBox(width: _sideColumn),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final h = context.hopwire;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              emptyMessage,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: h.onSurfaceMuted),
            ),
          ),
          if (!readOnly)
            TextButton(
              onPressed: _add,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: AppSpacing.s4,
                ),
                textStyle: Theme.of(context).textTheme.labelSmall,
              ),
              child: Text('+ $addLabel'),
            ),
        ],
      ),
    );
  }

  Widget _dataRow(BuildContext context, int index, {required bool isLast}) {
    final h = context.hopwire;
    final cs = Theme.of(context).colorScheme;
    final row = rows[index];

    final textColor =
        row.enabled ? cs.onSurface : cs.onSurface.withValues(alpha: 0.45);
    final style = AppTypography.monoSm.copyWith(color: textColor);

    Widget field({
      required String initial,
      required String hint,
      required ValueChanged<String> onChanged,
      required int flex,
      TextStyle? textStyle,
    }) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.cell,
            vertical: AppSpacing.s8,
          ),
          child: TextFormField(
            initialValue: initial,
            readOnly: readOnly,
            style: textStyle ?? style,
            onChanged: onChanged,
            decoration: bareInputDecoration(
              hintText: hint,
              hintStyle:
                  AppTypography.monoSm.copyWith(color: h.onSurfaceMuted),
            ),
          ),
        ),
      );
    }

    return Container(
      key: ValueKey(row.id),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: h.border)),
      ),
      child: Row(
        children: [
          if (showEnable && !readOnly)
            SizedBox(
              width: _sideColumn,
              child: Center(
                child: Checkbox(
                  value: row.enabled,
                  onChanged: (v) =>
                      _update(index, row.copyWith(enabled: v ?? true)),
                ),
              ),
            ),
          field(
            initial: row.key,
            hint: keyLabel.toLowerCase(),
            flex: 3,
            onChanged: (v) => _update(index, row.copyWith(key: v)),
          ),
          field(
            initial: row.value,
            hint: valueLabel.toLowerCase(),
            flex: 4,
            textStyle: valueColor == null
                ? null
                : style.copyWith(
                    color: row.enabled
                        ? valueColor
                        : valueColor!.withValues(alpha: 0.45),
                  ),
            onChanged: (v) => _update(index, row.copyWith(value: v)),
          ),
          if (showDescription)
            field(
              initial: row.description,
              hint: 'description',
              flex: 4,
              onChanged: (v) => _update(index, row.copyWith(description: v)),
            ),
          if (!readOnly)
            SizedBox(
              width: _sideColumn,
              child: IconButton(
                tooltip: 'Remove',
                onPressed: () => _remove(index),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
        ],
      ),
    );
  }
}
