import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dirty_scenarios_provider.g.dart';

/// Ids of scenarios whose editor has unsaved edits. Written by
/// [ScenarioEditor]; read by the scenario list (marker) and the quit prompt.
@Riverpod(keepAlive: true)
class DirtyScenarios extends _$DirtyScenarios {
  @override
  Set<int> build() => const {};

  void mark(int id, {required bool dirty}) {
    if (dirty == state.contains(id)) return;
    state = dirty ? {...state, id} : ({...state}..remove(id));
  }
}
