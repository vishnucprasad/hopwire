import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_dialogs.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

/// User-facing endpoint operations for the list pane. Each one shows any
/// dialog, calls the repository and keeps the selection sensible.
abstract final class EndpointActions {
  /// Returns true if an endpoint was created (and is now selected).
  static Future<bool> create(BuildContext context, WidgetRef ref) async {
    final workspace = await ref.read(currentWorkspaceProvider.future);
    if (!context.mounted) return false;

    final repo = ref.read(endpointRepositoryProvider);
    Endpoint? created;

    final ok = await showCreateEndpointDialog(
      context,
      onSubmit: (method, path, name) async {
        created = await repo.create(
          workspaceId: workspace.id,
          method: method,
          path: path,
          name: name,
        );
      },
    );

    if (ok && created != null) {
      ref.read(selectedEndpointProvider.notifier).select(created!.id);
      return true;
    }
    return false;
  }

  static Future<void> duplicate(
    BuildContext context,
    WidgetRef ref,
    EndpointSummary endpoint,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final copy = await ref.read(endpointRepositoryProvider).duplicate(
            endpoint.id,
          );
      ref.read(selectedEndpointProvider.notifier).select(copy.id);
    } on EndpointException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static Future<void> toggleEnabled(
    WidgetRef ref,
    EndpointSummary endpoint,
  ) async {
    final editor = endpointEditorProvider(endpoint.id);
    try {
      // Make sure the editor has loaded first, so it can't read the old
      // value after we have written the new one.
      await ref.read(editor.future);
      await ref.read(editor.notifier).setEnabled(!endpoint.enabled);
    } on EndpointException {
      // The endpoint was deleted meanwhile; the list is about to refresh.
    }
  }

  static Future<void> delete(
    BuildContext context,
    WidgetRef ref,
    EndpointSummary endpoint,
  ) async {
    final confirmed = await showDeleteEndpointDialog(context, endpoint);
    if (!confirmed) return;
    // If this was the selected endpoint, the selection falls back to the
    // first remaining one (see resolveSelectedId).
    await ref.read(endpointRepositoryProvider).delete(endpoint.id);
    ref.read(dirtyEndpointsProvider.notifier).mark(endpoint.id, dirty: false);
  }
}
