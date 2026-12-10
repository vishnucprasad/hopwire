import 'package:hopwire/features/scenarios/domain/scenario.dart';

/// The scenario that should be shown as selected: the user's choice if it
/// still exists, otherwise the active scenario, otherwise the first one.
/// Null for an empty list.
int? resolveSelectedScenarioId(List<ScenarioSummary> all, int? selected) {
  if (all.isEmpty) return null;
  if (selected != null && all.any((s) => s.id == selected)) return selected;
  return all.where((s) => s.isActive).firstOrNull?.id ?? all.first.id;
}

/// The active scenario, or null if the endpoint serves its default response.
ScenarioSummary? activeScenarioOf(List<ScenarioSummary> all) =>
    all.where((s) => s.isActive).firstOrNull;
