import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/features/workspaces/data/drift_workspace_repository.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';
import 'package:hopwire/features/workspaces/domain/workspace_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'workspace_providers.g.dart';

@Riverpod(keepAlive: true)
WorkspaceRepository workspaceRepository(Ref ref) {
  return DriftWorkspaceRepository(ref.watch(appDatabaseProvider));
}

/// Every workspace, live. Updates on create / rename / delete.
@Riverpod(keepAlive: true)
Stream<List<Workspace>> workspaces(Ref ref) {
  return ref.watch(workspaceRepositoryProvider).watchAll();
}

/// The workspace the app is working in. Restored from settings on startup;
/// falls back to the first workspace if the saved one no longer exists.
///
/// Other features filter by `currentWorkspaceProvider`'s id.
@Riverpod(keepAlive: true)
class CurrentWorkspace extends _$CurrentWorkspace {
  @override
  Future<Workspace> build() async {
    final repo = ref.watch(workspaceRepositoryProvider);
    // Re-runs whenever the list changes (rename, delete), which keeps the
    // name shown in the UI fresh and handles deleting the current one.
    final all = await ref.watch(workspacesProvider.future);
    final savedId = await repo.getSelectedId();
    return all.firstWhere((w) => w.id == savedId, orElse: () => all.first);
  }

  Future<void> select(Workspace workspace) async {
    await ref.read(workspaceRepositoryProvider).setSelectedId(workspace.id);
    state = AsyncData(workspace);
  }
}
