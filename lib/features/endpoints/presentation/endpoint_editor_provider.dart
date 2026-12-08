import 'package:flutter/foundation.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'endpoint_editor_provider.g.dart';

/// What the editor shows: the last saved endpoint and the user's draft.
@immutable
class EndpointEditorState {
  const EndpointEditorState({
    required this.saved,
    required this.draft,
    this.saving = false,
    this.error,
  });

  /// Both start identical (nothing edited yet).
  factory EndpointEditorState.fresh(Endpoint endpoint) =>
      EndpointEditorState(saved: endpoint, draft: endpoint);

  final Endpoint saved;
  final Endpoint draft;
  final bool saving;

  /// Message from the last failed save (e.g. duplicate route).
  final String? error;

  bool get isDirty => draft != saved;

  EndpointEditorState copyWith({
    Endpoint? saved,
    Endpoint? draft,
    bool? saving,
    String? error,
    bool clearError = false,
  }) {
    return EndpointEditorState(
      saved: saved ?? this.saved,
      draft: draft ?? this.draft,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// One editor per endpoint id. Kept alive, so switching to another
/// endpoint and back doesn't lose unsaved edits.
@Riverpod(keepAlive: true)
class EndpointEditor extends _$EndpointEditor {
  @override
  Future<EndpointEditorState> build(int endpointId) async {
    // Registered before the first await. Keeps `enabled` correct when it is
    // toggled from the list's context menu while this editor is open.
    ref.listen(endpointSummariesProvider, (_, next) {
      final current = _current;
      if (current == null) return;
      final summary = switch (next) {
        AsyncData(:final value) =>
          value.where((e) => e.id == endpointId).firstOrNull,
        _ => null,
      };
      if (summary == null || summary.enabled == current.saved.enabled) return;
      state = AsyncData(
        current.copyWith(
          saved: current.saved.copyWith(enabled: summary.enabled),
          draft: current.draft.copyWith(enabled: summary.enabled),
        ),
      );
    });

    final endpoint =
        await ref.read(endpointRepositoryProvider).getById(endpointId);
    if (endpoint == null) {
      throw const EndpointException('This endpoint no longer exists.');
    }
    return EndpointEditorState.fresh(endpoint);
  }

  EndpointEditorState? get _current => switch (state) {
        AsyncData(:final value) => value,
        _ => null,
      };

  /// Applies [change] to the draft: `edit((d) => d.copyWith(path: '/x'))`.
  void edit(Endpoint Function(Endpoint draft) change) {
    final s = _current;
    if (s == null) return;
    state = AsyncData(s.copyWith(draft: change(s.draft), clearError: true));
  }

  /// Throws away unsaved edits.
  void discard() {
    final s = _current;
    if (s == null) return;
    state = AsyncData(EndpointEditorState.fresh(s.saved));
  }

  /// Saves the draft. On a rule violation the draft is kept and
  /// [EndpointEditorState.error] explains why.
  Future<void> save() async {
    final s = _current;
    if (s == null || s.saving || !s.isDirty) return;

    state = AsyncData(s.copyWith(saving: true, clearError: true));
    try {
      final saved = await ref.read(endpointRepositoryProvider).save(s.draft);
      // `saved` has the normalized path and trimmed name.
      state = AsyncData(EndpointEditorState.fresh(saved));
    } on EndpointException catch (e) {
      final latest = _current ?? s;
      state = AsyncData(latest.copyWith(saving: false, error: e.message));
    }
  }

  /// Applied immediately (not part of the draft), like the list's toggle.
  Future<void> setEnabled(bool enabled) async {
    await ref.read(endpointRepositoryProvider).setEnabled(endpointId, enabled);
    final s = _current;
    if (s == null) return;
    state = AsyncData(
      s.copyWith(
        saved: s.saved.copyWith(enabled: enabled),
        draft: s.draft.copyWith(enabled: enabled),
      ),
    );
  }
}
