import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_actions.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/status_badge.dart';

/// Right side of the Scenarios tab.
///
/// PLACEHOLDER: the next step replaces the body with the full scenario
/// editor (status, delay, headers, JSON body, Save). Activate / Deactivate
/// already works here.
class ScenarioDetailPane extends ConsumerWidget {
  const ScenarioDetailPane({super.key, required this.endpointId});

  final int endpointId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final selectedId = ref.watch(effectiveSelectedScenarioIdProvider(endpointId));

    final ScenarioSummary? scenario =
        switch (ref.watch(scenarioSummariesProvider(endpointId))) {
      AsyncData(:final value) =>
        value.where((s) => s.id == selectedId).firstOrNull,
      _ => null,
    };

    if (scenario == null) {
      return Center(
        child: Text(
          'Select a scenario to see its details.',
          style: tt.bodyMedium?.copyWith(color: h.onSurfaceMuted),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  scenario.name,
                  style: tt.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (scenario.isActive) ...[
                const SizedBox(width: AppSpacing.s8),
                AppBadge('Active Scenario', color: h.live),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              StatusBadge(scenario.statusCode),
              const SizedBox(width: AppSpacing.s8),
              AppBadge('${scenario.delayMs} ms'),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          if (scenario.isActive)
            OutlinedButton.icon(
              onPressed: () =>
                  ScenarioActions.toggleActive(context, ref, scenario),
              icon: const Icon(Icons.stop, size: 14),
              label: const Text('Deactivate Scenario'),
            )
          else
            FilledButton.icon(
              onPressed: () =>
                  ScenarioActions.toggleActive(context, ref, scenario),
              icon: const Icon(Icons.play_arrow, size: 14),
              label: const Text('Activate Scenario'),
            ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            'The scenario editor arrives in the next step.',
            style: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
