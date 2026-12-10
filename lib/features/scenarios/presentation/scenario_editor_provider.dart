import 'package:flutter/foundation.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_rules.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scenario_editor_provider.g.dart';

/// What the scenario editor shows: the last saved scenario and the draft.
@immutable
class ScenarioEditorState {
  const ScenarioEditorState({
    required this.saved,
    required this.draft,
    this.saving = false,
    this.error,
  });

  factory ScenarioEditorState.fresh(Scenario scenario) =>
      ScenarioEditorState(saved: scenario, draft: scenario);

  final Scenario saved;
  final Scenario draft;
  final bool saving;

  /// Message from the last failed save (e.g. duplicate name).
  final String? error;

  /// `isActive` is not an editable field, but it is part of [Scenario]
  /// equality. It is identical in [saved] and [draft] until a save, so
  /// activating a scenario elsewhere never shows up as an unsaved change.
  bool get isDirty => draft != saved;

  /// First rule the draft breaks, or null if it can be saved.
  String? get validationError =>
      ScenarioRules.validateName(draft.name) ??
      EndpointRules.validateStatusCode(draft.statusCode) ??
      EndpointRules.validateDelay(draft.delayMs) ??
      (draft.contentType.trim().isEmpty ? 'Enter a content type.' : null);

  ScenarioEditorState copyWith({
    Scenario? saved,
    Scenario? draft,
    bool? saving,
    String? error,
    bool clearError = false,
  }) {
    return ScenarioEditorState(
      saved: saved ?? this.saved,
      draft: draft ?? this.draft,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// One editor per scenario id. Kept alive, so switching scenarios (or
/// endpoints) doesn't lose unsaved edits.
@Riverpod(keepAlive: true)
class ScenarioEditor extends _$ScenarioEditor {
  @override
  Future<ScenarioEditorState> build(int scenarioId) async {
    final scenario =
        await ref.read(scenarioRepositoryProvider).getById(scenarioId);
    if (scenario == null) {
      throw const ScenarioException('This scenario no longer exists.');
    }
    return ScenarioEditorState.fresh(scenario);
  }

  ScenarioEditorState? get _current => switch (state) {
        AsyncData(:final value) => value,
        _ => null,
      };

  /// Publishes [next] and keeps the app-wide dirty set in sync.
  void _set(ScenarioEditorState next) {
    state = AsyncData(next);
    ref
        .read(dirtyScenariosProvider.notifier)
        .mark(scenarioId, dirty: next.isDirty);
  }

  /// Applies [change] to the draft: `edit((d) => d.copyWith(delayMs: 200))`.
  void edit(Scenario Function(Scenario draft) change) {
    final s = _current;
    if (s == null) return;
    _set(s.copyWith(draft: change(s.draft), clearError: true));
  }

  /// Throws away unsaved edits.
  void discard() {
    final s = _current;
    if (s == null) return;
    _set(ScenarioEditorState.fresh(s.saved));
  }

  /// Saves the draft. On a rule violation the draft is kept and
  /// [ScenarioEditorState.error] explains why.
  Future<void> save() async {
    final s = _current;
    if (s == null || s.saving || !s.isDirty) return;

    _set(s.copyWith(saving: true, clearError: true));
    try {
      final saved = await ref.read(scenarioRepositoryProvider).save(s.draft);
      // `saved` has the trimmed name and a fresh `isActive`.
      _set(ScenarioEditorState.fresh(saved));
    } on ScenarioException catch (e) {
      final latest = _current ?? s;
      _set(latest.copyWith(saving: false, error: e.message));
    }
  }
}
