import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/shared/widgets/key_value_table.dart';

/// Domain items → table rows, each with a fresh stable id.
List<KeyValueRow> rowsFromItems(List<KeyValueItem> items) {
  return [
    for (final item in items)
      KeyValueRow.blank().copyWith(
        enabled: item.enabled,
        key: item.name,
        value: item.value,
        description: item.description,
      ),
  ];
}

/// Table rows → domain items (the ids are dropped).
List<KeyValueItem> itemsFromRows(List<KeyValueRow> rows) {
  return [
    for (final row in rows)
      KeyValueItem(
        name: row.key,
        value: row.value,
        description: row.description,
        enabled: row.enabled,
      ),
  ];
}

/// [KeyValueTable] bound to a `List<KeyValueItem>` from an endpoint draft.
///
/// The table needs stable row ids to keep its text fields in sync, but the
/// draft has none, so this widget owns the rows. It only rebuilds them when
/// [items] changes from outside (Discard, or the list coming back from a
/// save), never in response to its own edits.
class KeyValueItemsEditor extends StatefulWidget {
  const KeyValueItemsEditor({
    super.key,
    required this.items,
    required this.onChanged,
    this.title,
    this.addLabel = 'Add',
    this.keyLabel = 'Key',
    this.valueLabel = 'Value',
    this.showDescription = false,
    this.showCount = false,
    this.emptyMessage = 'Nothing configured yet.',
    this.valueColor,
  });

  final List<KeyValueItem> items;
  final ValueChanged<List<KeyValueItem>> onChanged;
  final String? title;
  final String addLabel;
  final String keyLabel;
  final String valueLabel;
  final bool showDescription;
  final bool showCount;
  final String emptyMessage;
  final Color? valueColor;

  @override
  State<KeyValueItemsEditor> createState() => _KeyValueItemsEditorState();
}

class _KeyValueItemsEditorState extends State<KeyValueItemsEditor> {
  late List<KeyValueRow> _rows = rowsFromItems(widget.items);

  @override
  void didUpdateWidget(KeyValueItemsEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(itemsFromRows(_rows), widget.items)) {
      _rows = rowsFromItems(widget.items);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyValueTable(
      title: widget.title,
      addLabel: widget.addLabel,
      keyLabel: widget.keyLabel,
      valueLabel: widget.valueLabel,
      showDescription: widget.showDescription,
      showCount: widget.showCount,
      emptyMessage: widget.emptyMessage,
      valueColor: widget.valueColor,
      rows: _rows,
      onChanged: (rows) {
        setState(() => _rows = rows);
        widget.onChanged(itemsFromRows(rows));
      },
    );
  }
}
