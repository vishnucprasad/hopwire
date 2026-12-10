import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_list_logic.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scenario_list_providers.g.dart';

/// The scenario the user clicked, per endpoint. May be stale (deleted);
/// read [effectiveSelectedScenarioId] for the one to actually show.
@Riverpod(keepAlive: true)
class SelectedScenario extends _$SelectedScenario {
  @override
  int? build(int endpointId) => null;

  void select(int? id) => state = id;
}

/// Selected scenario id after falling back to the active (or first) one.
@riverpod
int? effectiveSelectedScenarioId(Ref ref, int endpointId) {
  final list = switch (ref.watch(scenarioSummariesProvider(endpointId))) {
    AsyncData(:final value) => value,
    _ => const <ScenarioSummary>[],
  };
  return resolveSelectedScenarioId(
    list,
    ref.watch(selectedScenarioProvider(endpointId)),
  );
}
