import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/features/scenarios/data/drift_scenario_repository.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scenario_providers.g.dart';

@Riverpod(keepAlive: true)
ScenarioRepository scenarioRepository(Ref ref) {
  return DriftScenarioRepository(ref.watch(appDatabaseProvider));
}

/// Scenarios of one endpoint, live.
@riverpod
Stream<List<ScenarioSummary>> scenarioSummaries(Ref ref, int endpointId) {
  return ref.watch(scenarioRepositoryProvider).watchSummaries(endpointId);
}
