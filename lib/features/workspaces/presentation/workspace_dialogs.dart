import 'package:flutter/material.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';

/// Name prompt used for both creating and renaming.
///
/// [onSubmit] does the actual work. If it throws a [WorkspaceException] the
/// dialog stays open and shows the message under the field. Returns true if
/// it completed successfully.
Future<bool> showWorkspaceNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required Future<void> Function(String name) onSubmit,
  String initialName = '',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _WorkspaceNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      onSubmit: onSubmit,
    ),
  );
  return result ?? false;
}

class _WorkspaceNameDialog extends StatefulWidget {
  const _WorkspaceNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.onSubmit,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final Future<void> Function(String name) onSubmit;

  @override
  State<_WorkspaceNameDialog> createState() => _WorkspaceNameDialogState();
}

class _WorkspaceNameDialogState extends State<_WorkspaceNameDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialName.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_controller.text);
      if (mounted) Navigator.of(context).pop(true);
    } on WorkspaceException catch (e) {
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
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: _error,
            counterText: '',
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Returns true if the user confirmed.
Future<bool> showDeleteWorkspaceDialog(
  BuildContext context,
  Workspace workspace,
) async {
  final cs = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete workspace'),
      content: SizedBox(
        width: 360,
        child: Text(
          'Delete “${workspace.name}”? Its endpoints and scenarios are '
          'deleted permanently. Request history is kept.',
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
          child: const Text('Delete Workspace'),
        ),
      ],
    ),
  );
  return result ?? false;
}
