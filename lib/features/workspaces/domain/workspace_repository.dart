import 'package:hopwire/features/workspaces/domain/workspace.dart';

abstract interface class WorkspaceRepository {
  /// All workspaces, oldest first. Emits again on every change.
  Stream<List<Workspace>> watchAll();

  /// Throws [WorkspaceException] for an empty, too long or duplicate name
  /// (duplicates are compared case-insensitively).
  Future<Workspace> create(String name);

  /// Same validation as [create]; renaming to the same name with different
  /// casing is allowed.
  Future<void> rename(int id, String name);

  /// Deletes the workspace together with its endpoints and scenarios.
  /// Throws [WorkspaceException] if it is the last workspace.
  Future<void> delete(int id);

  /// The workspace the user last selected, or null if none was saved.
  Future<int?> getSelectedId();

  Future<void> setSelectedId(int id);
}
