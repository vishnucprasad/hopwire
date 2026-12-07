import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_dialogs.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

/// User-facing workspace operations: show the dialog, call the repository,
/// update the selection. Called from the sidebar menu.
abstract final class WorkspaceActions {
  static Future<void> create(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(workspaceRepositoryProvider);
    Workspace? created;

    final ok = await showWorkspaceNameDialog(
      context,
      title: 'New workspace',
      confirmLabel: 'Create Workspace',
      onSubmit: (name) async => created = await repo.create(name),
    );

    // Switch to the workspace the user just created.
    if (ok && created != null) {
      await ref.read(currentWorkspaceProvider.notifier).select(created!);
    }
  }

  static Future<void> rename(
    BuildContext context,
    WidgetRef ref,
    Workspace workspace,
  ) {
    final repo = ref.read(workspaceRepositoryProvider);
    return showWorkspaceNameDialog(
      context,
      title: 'Rename workspace',
      confirmLabel: 'Save Changes',
      initialName: workspace.name,
      onSubmit: (name) => repo.rename(workspace.id, name),
    );
  }

  static Future<void> delete(
    BuildContext context,
    WidgetRef ref,
    Workspace workspace,
  ) async {
    final repo = ref.read(workspaceRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDeleteWorkspaceDialog(context, workspace);
    if (!confirmed) return;

    try {
      await repo.delete(workspace.id);
      // currentWorkspaceProvider rebuilds itself from the updated list.
    } on WorkspaceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
