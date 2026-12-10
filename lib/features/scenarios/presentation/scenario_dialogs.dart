import 'package:flutter/material.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';

/// Returns true if the user confirmed.
Future<bool> showDeleteScenarioDialog(
  BuildContext context,
  ScenarioSummary scenario,
) async {
  final cs = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete scenario'),
      content: SizedBox(
        width: 380,
        child: Text(
          'Delete “${scenario.name}”? '
          '${scenario.isActive ? 'It is the active scenario, so the endpoint '
              'will go back to its default response. ' : ''}'
          'This cannot be undone.',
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
          child: const Text('Delete Scenario'),
        ),
      ],
    ),
  );
  return result ?? false;
}
