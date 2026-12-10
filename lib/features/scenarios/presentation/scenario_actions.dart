import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_rules.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_dialogs.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';

/// User-facing scenario operations. Each calls the repository, shows a
/// message if a rule is broken, and keeps the selection sensible.
abstract final class ScenarioActions {
  /// Adds a scenario from [preset] and selects it. The name is made unique
  /// automatically ("Server Error 2").
  static Future<void> addFromPreset(
    BuildContext context,
    WidgetRef ref,
    int endpointId,
    ScenarioPreset preset,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final existing =
          await ref.read(scenarioSummariesProvider(endpointId).future);
      final created = await ref.read(scenarioRepositoryProvider).create(
            endpointId: endpointId,
            name: ScenarioRules.uniqueName(
              existing.map((s) => s.name),
              preset.label,
            ),
            description: preset.description,
            statusCode: preset.statusCode,
            delayMs: preset.delayMs,
            responseBody: preset.responseBody,
          );
      ref.read(selectedScenarioProvider(endpointId).notifier).select(created.id);
    } on ScenarioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Makes an inactive scenario active, or clears the active one.
  static Future<void> toggleActive(
    BuildContext context,
    WidgetRef ref,
    ScenarioSummary scenario,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(scenarioRepositoryProvider);
    try {
      if (scenario.isActive) {
        await repo.clearActive(scenario.endpointId);
      } else {
        await repo.setActive(scenario.id);
      }
    } on ScenarioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static Future<void> duplicate(
    BuildContext context,
    WidgetRef ref,
    ScenarioSummary scenario,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final copy =
          await ref.read(scenarioRepositoryProvider).duplicate(scenario.id);
      ref
          .read(selectedScenarioProvider(scenario.endpointId).notifier)
          .select(copy.id);
    } on ScenarioException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static Future<void> delete(
    BuildContext context,
    WidgetRef ref,
    ScenarioSummary scenario,
  ) async {
    final confirmed = await showDeleteScenarioDialog(context, scenario);
    if (!confirmed) return;
    // The selection falls back to the active or first scenario by itself.
    await ref.read(scenarioRepositoryProvider).delete(scenario.id);
    ref.read(dirtyScenariosProvider.notifier).mark(scenario.id, dirty: false);
  }
}
