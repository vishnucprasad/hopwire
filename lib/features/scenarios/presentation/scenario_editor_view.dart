import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/features/endpoints/presentation/response_fields.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_actions.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_editor_provider.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/bare_input_decoration.dart';

/// Editor for one scenario: name, description, activation, Save / Discard
/// and the response fields. Ctrl+S (⌘S on macOS) saves.
class ScenarioEditorView extends ConsumerStatefulWidget {
  const ScenarioEditorView({
    super.key,
    required this.editor,
    required this.isActive,
  });

  final ScenarioEditorState editor;

  /// Live value from the scenario list (the editor's own copy can be stale
  /// because activation happens outside the draft).
  final bool isActive;

  @override
  ConsumerState<ScenarioEditorView> createState() => _ScenarioEditorViewState();
}

class _ScenarioEditorViewState extends ConsumerState<ScenarioEditorView> {
  late final TextEditingController _name;
  late final TextEditingController _description;

  Scenario get _draft => widget.editor.draft;

  ScenarioEditor get _notifier =>
      ref.read(scenarioEditorProvider(_draft.id).notifier);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _draft.name);
    _description = TextEditingController(text: _draft.description);
  }

  @override
  void didUpdateWidget(ScenarioEditorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Typing already matches the draft, so this only fires for external
    // changes: Discard, or a save that trimmed the name.
    if (_name.text != _draft.name) _name.text = _draft.name;
    if (_description.text != _draft.description) {
      _description.text = _draft.description;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() => _notifier.save();

  void _toggleActive() {
    final d = _draft;
    ScenarioActions.toggleActive(
      context,
      ref,
      ScenarioSummary(
        id: d.id,
        endpointId: d.endpointId,
        name: d.name,
        statusCode: d.statusCode,
        delayMs: d.delayMs,
        isActive: widget.isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final state = widget.editor;
    final d = state.draft;

    final canSave =
        state.isDirty && !state.saving && state.validationError == null;
    final errorText = state.validationError ?? state.error;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: h.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: TextField(
                          controller: _name,
                          style: tt.titleMedium,
                          decoration: bareInputDecoration(
                            hintText: 'Scenario name',
                            hintStyle: tt.titleMedium
                                ?.copyWith(color: h.onSurfaceMuted),
                          ),
                          onChanged: (v) =>
                              _notifier.edit((x) => x.copyWith(name: v)),
                        ),
                      ),
                    ),
                    if (widget.isActive) ...[
                      const SizedBox(width: AppSpacing.s8),
                      AppBadge('Active Scenario', color: h.live),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                TextField(
                  controller: _description,
                  style: tt.bodySmall,
                  decoration: bareInputDecoration(
                    hintText: 'Add a description',
                    hintStyle: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
                  ),
                  onChanged: (v) =>
                      _notifier.edit((x) => x.copyWith(description: v)),
                ),
                const SizedBox(height: AppSpacing.s12),
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _toggleActive,
                      icon: Icon(
                        widget.isActive ? Icons.stop : Icons.play_arrow,
                        size: 14,
                      ),
                      label: Text(
                        widget.isActive
                            ? 'Deactivate Scenario'
                            : 'Activate Scenario',
                      ),
                    ),
                    if (state.isDirty) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: h.warning,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        'Unsaved changes',
                        style: tt.labelSmall?.copyWith(color: h.warning),
                      ),
                      TextButton(
                        onPressed: state.saving ? null : _notifier.discard,
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s8,
                            vertical: 2,
                          ),
                          textStyle: tt.labelSmall,
                        ),
                        child: const Text('Discard'),
                      ),
                    ],
                    FilledButton.icon(
                      onPressed: canSave ? _save : null,
                      icon: state.saving
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.38),
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 14),
                      label: const Text('Save Changes'),
                    ),
                  ],
                ),
                if (errorText != null) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: [
                      Icon(Icons.error_outline, size: 14, color: h.danger),
                      const SizedBox(width: AppSpacing.s4),
                      Flexible(
                        child: Text(
                          errorText,
                          style: tt.labelSmall?.copyWith(color: h.danger),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: ResponseFields(
                resetKey: 'scenario-${d.id}',
                bodyLabel: 'Scenario JSON Body',
                headersTitle: 'Scenario Headers',
                bodyMaxHeight: 360,
                statusCode: d.statusCode,
                delayMs: d.delayMs,
                contentType: d.contentType,
                responseBody: d.responseBody,
                headers: d.headers,
                onStatusCodeChanged: (c) =>
                    _notifier.edit((x) => x.copyWith(statusCode: c)),
                onDelayChanged: (ms) =>
                    _notifier.edit((x) => x.copyWith(delayMs: ms)),
                onBodyChanged: (b) =>
                    _notifier.edit((x) => x.copyWith(responseBody: b)),
                onHeadersChanged: (items) =>
                    _notifier.edit((x) => x.copyWith(headers: items)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
