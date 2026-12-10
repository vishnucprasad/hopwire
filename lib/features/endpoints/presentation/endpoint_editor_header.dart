import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/scenarios/domain/scenario_list_logic.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';
import 'package:hopwire/shared/widgets/bare_input_decoration.dart';

/// Top of the endpoint editor: title, status badge, Enabled / Test Route /
/// Save Changes, and the method + path row.
class EndpointEditorHeader extends ConsumerStatefulWidget {
  const EndpointEditorHeader({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  ConsumerState<EndpointEditorHeader> createState() =>
      _EndpointEditorHeaderState();
}

class _EndpointEditorHeaderState extends ConsumerState<EndpointEditorHeader> {
  late final TextEditingController _name;
  late final TextEditingController _path;

  Endpoint get _draft => widget.editor.draft;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _draft.name);
    _path = TextEditingController(text: _draft.path);
  }

  @override
  void didUpdateWidget(EndpointEditorHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Typing already matches the draft, so this only fires for external
    // changes: Discard, or a save that normalized the path / trimmed the name.
    if (_name.text != _draft.name) _name.text = _draft.name;
    if (_path.text != _draft.path) _path.text = _draft.path;
  }

  @override
  void dispose() {
    _name.dispose();
    _path.dispose();
    super.dispose();
  }

  EndpointEditor get _notifier =>
      ref.read(endpointEditorProvider(_draft.id).notifier);

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final state = widget.editor;
    final draft = state.draft;

    final pathError = EndpointRules.validatePath(draft.path);
    final canSave =
        state.isDirty && !state.saving && state.validationError == null;
    final errorText = pathError ?? state.error;

    // The badge names what the server will answer with: the active
    // scenario, or the default response when none is active.
    final active =
        switch (ref.watch(scenarioSummariesProvider(draft.id))) {
      AsyncData(:final value) => activeScenarioOf(value),
      _ => null,
    };
    final badgeText = active != null
        ? 'Active: ${active.name} (${active.statusCode})'
        : 'Active: Default (${draft.statusCode})';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s24,
        AppSpacing.s24,
        AppSpacing.s16,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: h.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Row 1: title + actions ─────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: TextField(
                          controller: _name,
                          style: tt.headlineSmall,
                          decoration: bareInputDecoration(
                            hintText: 'Untitled endpoint',
                            hintStyle: tt.headlineSmall
                                ?.copyWith(color: h.onSurfaceMuted),
                          ),
                          onChanged: (v) =>
                              _notifier.edit((d) => d.copyWith(name: v)),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    // Phase 4: shows the active scenario instead.
                    Flexible(
                      child: AppBadge(badgeText, color: h.live),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s16),
              if (state.isDirty) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: h.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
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
                const SizedBox(width: AppSpacing.s8),
              ],
              Text(
                'Enabled',
                style: tt.labelSmall?.copyWith(color: h.onSurfaceMuted),
              ),
              const SizedBox(width: AppSpacing.s8),
              Checkbox(
                value: draft.enabled,
                onChanged: (v) => _notifier.setEnabled(v ?? true),
              ),
              const SizedBox(width: AppSpacing.s12),
              Tooltip(
                message: 'Test Route opens the Request Runner (coming later).',
                child: OutlinedButton.icon(
                  onPressed: null, // wired up when the Request Runner exists
                  icon: const Icon(Icons.play_arrow, size: 14),
                  label: const Text('Test Route'),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              FilledButton.icon(
                onPressed: canSave ? _notifier.save : null,
                icon: state.saving
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.onSurface.withValues(alpha: 0.38),
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 14),
                label: const Text('Save Changes'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),

          // ── Row 2: method + path ───────────────────────────────────
          Row(
            children: [
              DropdownMenu<HttpMethod>(
                // New key when the method changes (e.g. Discard), because
                // DropdownMenu only reads initialSelection once.
                key: ValueKey('${draft.id}-${draft.method.name}'),
                width: 128,
                initialSelection: draft.method,
                requestFocusOnTap: false,
                textStyle: AppTypography.monoSm.copyWith(
                  color: h.methodColor(draft.method.label),
                ),
                dropdownMenuEntries: [
                  for (final m in HttpMethod.values)
                    DropdownMenuEntry(
                      value: m,
                      label: m.label,
                      style: ButtonStyle(
                        textStyle: const WidgetStatePropertyAll(
                          AppTypography.monoSm,
                        ),
                        foregroundColor: WidgetStatePropertyAll(
                          h.methodColor(m.label),
                        ),
                      ),
                    ),
                ],
                onSelected: (m) {
                  if (m != null) _notifier.edit((d) => d.copyWith(method: m));
                },
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: _PathField(
                  controller: _path,
                  prefix: ref.watch(serverBaseUrlProvider),
                  hasError: errorText != null,
                  onChanged: (v) => _notifier.edit((d) => d.copyWith(path: v)),
                ),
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
    );
  }
}

/// `http://127.0.0.1:8080 | /api/products` with a focus ring on the whole
/// field, as in the mockup.
class _PathField extends StatefulWidget {
  const _PathField({
    required this.controller,
    required this.prefix,
    required this.hasError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String prefix;
  final bool hasError;
  final ValueChanged<String> onChanged;

  @override
  State<_PathField> createState() => _PathFieldState();
}

class _PathFieldState extends State<_PathField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final cs = Theme.of(context).colorScheme;

    final borderColor = widget.hasError
        ? cs.error
        : (_focused ? cs.primary : h.border);

    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: Container(
        decoration: BoxDecoration(
          color: h.input,
          borderRadius: AppRadius.rBase,
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s8,
              ),
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: h.border)),
              ),
              child: Text(
                widget.prefix,
                style: AppTypography.monoSm.copyWith(color: h.onSurfaceMuted),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                child: TextField(
                  controller: widget.controller,
                  style: AppTypography.monoSm.copyWith(color: cs.onSurface),
                  decoration: bareInputDecoration(hintText: '/api/products'),
                  onChanged: widget.onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
