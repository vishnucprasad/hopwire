import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/app/theme/app_typography.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/shared/widgets/app_badge.dart';

/// "Authentication" section of the Request tab: None or Bearer Token.
///
/// With Bearer Token the mock server requires `Authorization: Bearer token` and answers 401 otherwise. An empty token accepts any
/// non-empty bearer token.
class AuthSection extends ConsumerStatefulWidget {
  const AuthSection({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  ConsumerState<AuthSection> createState() => _AuthSectionState();
}

class _AuthSectionState extends ConsumerState<AuthSection> {
  late final TextEditingController _token;
  bool _hidden = false;

  Endpoint get _draft => widget.editor.draft;

  EndpointEditor get _notifier =>
      ref.read(endpointEditorProvider(_draft.id).notifier);

  @override
  void initState() {
    super.initState();
    _token = TextEditingController(text: _draft.authToken);
  }

  @override
  void didUpdateWidget(AuthSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Typing already matches the draft; this only fires for Discard or a
    // save that trimmed the token.
    if (_token.text != _draft.authToken) _token.text = _draft.authToken;
  }

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final isBearer = _draft.authType == AuthType.bearer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Authentication', style: tt.titleSmall),
            const SizedBox(width: AppSpacing.s8),
            AppBadge(_draft.authType.label),
            const Spacer(),
            DropdownMenu<AuthType>(
              // DropdownMenu reads initialSelection once; the key follows
              // the type so Discard shows the right value.
              key: ValueKey('auth-${_draft.authType.name}'),
              width: 180,
              initialSelection: _draft.authType,
              requestFocusOnTap: false,
              textStyle: AppTypography.monoSm.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              dropdownMenuEntries: [
                for (final t in AuthType.values)
                  DropdownMenuEntry(value: t, label: t.label),
              ],
              onSelected: (t) {
                if (t != null) _notifier.edit((d) => d.copyWith(authType: t));
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: h.sidebar,
            borderRadius: AppRadius.rMd,
            border: Border.all(color: h.border),
          ),
          child: isBearer ? _bearerBody(context) : _noneBody(context),
        ),
      ],
    );
  }

  Widget _noneBody(BuildContext context) {
    final h = context.hopwire;
    return Row(
      children: [
        Icon(Icons.lock_open_outlined, size: 18, color: h.onSurfaceMuted),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Text(
            'No authentication required. Choose Bearer Token to require an '
            'Authorization header on this route.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: h.onSurfaceMuted),
          ),
        ),
      ],
    );
  }

  Widget _bearerBody(BuildContext context) {
    final h = context.hopwire;
    final tt = Theme.of(context).textTheme;
    final error = EndpointRules.validateAuthToken(
      _draft.authType,
      _draft.authToken,
    );
    final shown = _draft.authToken.trim().isEmpty
        ? '<any token>'
        : _draft.authToken.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Expected token',
          style: tt.labelSmall?.copyWith(color: h.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.s4),
        TextField(
          controller: _token,
          obscureText: _hidden,
          enableSuggestions: false,
          autocorrect: false,
          style: AppTypography.monoSm.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'Leave empty to accept any bearer token',
            errorText: error,
            suffixIcon: IconButton(
              tooltip: _hidden ? 'Show token' : 'Hide token',
              onPressed: () => setState(() => _hidden = !_hidden),
              icon: Icon(
                _hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          onChanged: (v) => _notifier.edit((d) => d.copyWith(authToken: v)),
        ),
        const SizedBox(height: AppSpacing.s12),
        Text(
          'Sent by the client as',
          style: tt.labelSmall?.copyWith(color: h.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          _hidden
              ? 'Authorization: Bearer ••••••••'
              : 'Authorization: Bearer $shown',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.monoSm.copyWith(color: h.live),
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 16, color: h.onSurfaceMuted),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                'Requests without a matching Authorization header get '
                '401 Unauthorized. The token is stored in plain text in the '
                'local database, so use test tokens only.',
                style: tt.bodySmall?.copyWith(color: h.onSurfaceMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
