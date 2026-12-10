import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_rules.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_actions.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_detail_pane.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_item.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';

/// "Scenarios" tab: alternative responses for one endpoint. The active one
/// decides what the server answers; with none active the default response
/// (Response tab) is used.
class ScenariosTab extends ConsumerWidget {
  const ScenariosTab({super.key, required this.editor});

  final EndpointEditorState editor;

  int get _endpointId => editor.draft.id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final baseUrl = ref.watch(serverBaseUrlProvider);

    final Widget body = switch (ref.watch(scenarioSummariesProvider(_endpointId))) {
      AsyncData(:final value) when value.isEmpty => _empty(context, ref),
      AsyncData(:final value) => _masterDetail(context, ref, value),
      AsyncError(:final error) => Center(child: Text('Could not load scenarios.\n$error')),
      _ => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
    };

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Response Scenarios', style: tt.titleMedium),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Choose which scenario is served by '
                      '$baseUrl${editor.saved.path}, or customize each '
                      'scenario\'s status, delay, headers and payload.',
                      style: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s16),
              _AddScenarioButton(endpointId: _endpointId),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, WidgetRef ref) {
    final h = context.hopwire;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: _panelDecoration(h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_outlined, size: 32, color: h.onSurfaceMuted),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'No scenarios yet',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'This endpoint serves its default response. Add a scenario to '
            'switch between success, empty and error responses.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: h.onSurfaceMuted),
          ),
        ],
      ),
    );
  }

  Widget _masterDetail(
    BuildContext context,
    WidgetRef ref,
    List<ScenarioSummary> scenarios,
  ) {
    final h = context.hopwire;
    final selectedId = ref.watch(effectiveSelectedScenarioIdProvider(_endpointId));
    final dirtyIds = ref.watch(dirtyScenariosProvider);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 260,
          clipBehavior: Clip.antiAlias,
          decoration: _panelDecoration(h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s12,
                  vertical: AppSpacing.s8,
                ),
                decoration: BoxDecoration(
                  color: h.elevated,
                  border: Border(bottom: BorderSide(color: h.border)),
                ),
                child: Text(
                  'CONFIGURED SCENARIOS',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: h.onSurfaceMuted),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: scenarios.length,
                  itemBuilder: (context, i) {
                    final sc = scenarios[i];
                    return ScenarioListItem(
                      key: ValueKey(sc.id),
                      scenario: sc,
                      selected: sc.id == selectedId,
                      dirty: dirtyIds.contains(sc.id),
                      onTap: () => ref
                          .read(selectedScenarioProvider(_endpointId).notifier)
                          .select(sc.id),
                      onToggleActive: () =>
                          ScenarioActions.toggleActive(context, ref, sc),
                      onDuplicate: () =>
                          ScenarioActions.duplicate(context, ref, sc),
                      onDelete: () => ScenarioActions.delete(context, ref, sc),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: _panelDecoration(h),
            child: ScenarioDetailPane(endpointId: _endpointId),
          ),
        ),
      ],
    );
  }

  BoxDecoration _panelDecoration(HopwireThemeExtension h) => BoxDecoration(
        color: h.sidebar,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: h.border),
      );
}

/// "Add Scenario" button that opens a menu of presets.
class _AddScenarioButton extends ConsumerWidget {
  const _AddScenarioButton({required this.endpointId});

  final int endpointId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, AppSpacing.s4),
      menuChildren: [
        for (final preset in ScenarioPreset.all)
          MenuItemButton(
            onPressed: () => ScenarioActions.addFromPreset(
              context,
              ref,
              endpointId,
              preset,
            ),
            child: Text(preset.label),
          ),
      ],
      builder: (context, controller, _) => FilledButton.icon(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.add, size: 14),
        label: const Text('Add Scenario'),
      ),
    );
  }
}
