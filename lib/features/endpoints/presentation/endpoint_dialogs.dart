import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';

/// Create Endpoint dialog. [onSubmit] does the work; if it throws an
/// [EndpointException] the dialog stays open and shows the message under
/// the path field. Returns true once [onSubmit] succeeded.
Future<bool> showCreateEndpointDialog(
  BuildContext context, {
  required Future<void> Function(HttpMethod method, String path, String name)
      onSubmit,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _CreateEndpointDialog(onSubmit: onSubmit),
  );
  return result ?? false;
}

class _CreateEndpointDialog extends StatefulWidget {
  const _CreateEndpointDialog({required this.onSubmit});

  final Future<void> Function(HttpMethod method, String path, String name)
      onSubmit;

  @override
  State<_CreateEndpointDialog> createState() => _CreateEndpointDialogState();
}

class _CreateEndpointDialogState extends State<_CreateEndpointDialog> {
  final _path = TextEditingController();
  final _name = TextEditingController();
  HttpMethod _method = HttpMethod.get;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _path.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_method, _path.text, _name.text);
      if (mounted) Navigator.of(context).pop(true);
    } on EndpointException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create endpoint'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownMenu<HttpMethod>(
                  width: 128,
                  label: const Text('Method'),
                  initialSelection: _method,
                  textStyle: AppTypography.monoSm.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  dropdownMenuEntries: [
                    for (final m in HttpMethod.values)
                      DropdownMenuEntry(value: m, label: m.label),
                  ],
                  onSelected: (m) {
                    if (m != null) setState(() => _method = m);
                  },
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: TextField(
                    controller: _path,
                    autofocus: true,
                    style: AppTypography.monoSm,
                    decoration: InputDecoration(
                      labelText: 'Path',
                      hintText: '/api/products',
                      errorText: _error,
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Name (optional)',
                hintText: 'List catalog products',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Create Endpoint'),
        ),
      ],
    );
  }
}

/// Returns true if the user confirmed.
Future<bool> showDeleteEndpointDialog(
  BuildContext context,
  EndpointSummary endpoint,
) async {
  final cs = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete endpoint'),
      content: SizedBox(
        width: 380,
        child: Text(
          'Delete “${endpoint.displayName}”? Its headers and scenarios are '
          'deleted too. This cannot be undone.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete Endpoint'),
        ),
      ],
    ),
  );
  return result ?? false;
}
