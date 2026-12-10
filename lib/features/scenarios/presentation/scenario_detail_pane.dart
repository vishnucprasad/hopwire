import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_editor_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_editor_view.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';

/// Right side of the Scenarios tab: the editor for the selected scenario.
class ScenarioDetailPane extends ConsumerWidget {
  const ScenarioDetailPane({super.key, required this.endpointId});

  final int endpointId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId =
        ref.watch(effectiveSelectedScenarioIdProvider(endpointId));

    if (selectedId == null) {
      return const _Message('Select a scenario to edit it.');
    }

    // Live activation state comes from the list, not from the draft.
    final ScenarioSummary? summary =
        switch (ref.watch(scenarioSummariesProvider(endpointId))) {
      AsyncData(:final value) =>
        value.where((s) => s.id == selectedId).firstOrNull,
      _ => null,
    };

    return switch (ref.watch(scenarioEditorProvider(selectedId))) {
      AsyncData(:final value) => ScenarioEditorView(
          // New State per scenario, so text fields start from its values.
          key: ValueKey(selectedId),
          editor: value,
          isActive: summary?.isActive ?? false,
        ),
      AsyncError(:final error) => _Message('Could not open this scenario.\n$error'),
      _ => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.hopwire.onSurfaceMuted),
        ),
      ),
    );
  }
}
