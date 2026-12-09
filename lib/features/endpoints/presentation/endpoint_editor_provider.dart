import 'package:flutter/foundation.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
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

  /// First rule the draft breaks (path, status, delay, content type), or
  /// null if it can be saved. Same rules the repository enforces.
  String? get validationError =>
      EndpointRules.validatePath(draft.path) ??
      EndpointRules.validateStatusCode(draft.statusCode) ??
      EndpointRules.validateDelay(draft.delayMs) ??
      EndpointRules.validateAuthToken(draft.authType, draft.authToken) ??
      (draft.contentType.trim().isEmpty ? 'Enter a content type.' : null);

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

  /// Publishes [next] and keeps the app-wide dirty set in sync.
  void _set(EndpointEditorState next) {
    state = AsyncData(next);
    ref
        .read(dirtyEndpointsProvider.notifier)
        .mark(endpointId, dirty: next.isDirty);
  }

  /// Applies [change] to the draft: `edit((d) => d.copyWith(path: '/x'))`.
  void edit(Endpoint Function(Endpoint draft) change) {
    final s = _current;
    if (s == null) return;
    _set(s.copyWith(draft: change(s.draft), clearError: true));
  }

  /// Throws away unsaved edits.
  void discard() {
    final s = _current;
    if (s == null) return;
    _set(EndpointEditorState.fresh(s.saved));
  }

  /// Saves the draft. On a rule violation the draft is kept and
  /// [EndpointEditorState.error] explains why.
  Future<void> save() async {
    final s = _current;
    if (s == null || s.saving || !s.isDirty) return;

    _set(s.copyWith(saving: true, clearError: true));
    try {
      final saved = await ref.read(endpointRepositoryProvider).save(s.draft);
      // `saved` has the normalized path and trimmed name.
      _set(EndpointEditorState.fresh(saved));
    } on EndpointException catch (e) {
      final latest = _current ?? s;
      _set(latest.copyWith(saving: false, error: e.message));
    }
  }

  /// Applied immediately (not part of the draft). The list's Enable/Disable
  /// menu item goes through here too, so there is a single code path and
  /// an open editor always shows the right value.
  Future<void> setEnabled(bool enabled) async {
    await ref.read(endpointRepositoryProvider).setEnabled(endpointId, enabled);
    final s = _current;
    if (s == null) return;
    _set(
      s.copyWith(
        saved: s.saved.copyWith(enabled: enabled),
        draft: s.draft.copyWith(enabled: enabled),
      ),
    );
  }
}
