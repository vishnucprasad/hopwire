import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/theme/app_tokens.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/response_fields.dart';

/// "Response" tab: the endpoint's default response. Everything edits the
/// draft; Save Changes persists it.
class ResponseTab extends ConsumerWidget {
  const ResponseTab({super.key, required this.editor});

  final EndpointEditorState editor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = editor.draft;
    final notifier = ref.read(endpointEditorProvider(d.id).notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.page),
      child: ResponseFields(
        resetKey: d.id,
        statusCode: d.statusCode,
        delayMs: d.delayMs,
        contentType: d.contentType,
        responseBody: d.responseBody,
        headers: d.responseHeaders,
        onStatusCodeChanged: (c) =>
            notifier.edit((x) => x.copyWith(statusCode: c)),
        onDelayChanged: (ms) => notifier.edit((x) => x.copyWith(delayMs: ms)),
        onBodyChanged: (b) =>
            notifier.edit((x) => x.copyWith(responseBody: b)),
        onHeadersChanged: (items) =>
            notifier.edit((x) => x.copyWith(responseHeaders: items)),
      ),
    );
  }
}
