import 'package:drift/drift.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/setting_keys.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';
import 'package:hopwire/features/workspaces/domain/workspace_repository.dart';

class DriftWorkspaceRepository implements WorkspaceRepository {
  DriftWorkspaceRepository(this._db);

  static const maxNameLength = 80;

  final AppDatabase _db;

  Workspace _map(WorkspaceRow r) => Workspace(
        id: r.id,
        name: r.name,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      );

  @override
  Stream<List<Workspace>> watchAll() {
    final query = _db.select(_db.workspaces)
      ..orderBy([(w) => OrderingTerm.asc(w.id)]);
    return query.watch().map((rows) => rows.map(_map).toList());
  }

  /// Trims and validates [raw]; returns the cleaned name.
  Future<String> _validName(String raw, {int? excludeId}) async {
    final name = raw.trim();
    if (name.isEmpty) {
      throw const WorkspaceException('Enter a workspace name.');
    }
    if (name.length > maxNameLength) {
      throw const WorkspaceException(
        'Use $maxNameLength characters or fewer.',
      );
    }
    // The table is tiny, so comparing in Dart keeps this simple.
    final rows = await _db.select(_db.workspaces).get();
    final clash = rows.any(
      (r) => r.id != excludeId && r.name.toLowerCase() == name.toLowerCase(),
    );
    if (clash) {
      throw const WorkspaceException('A workspace with this name exists.');
    }
    return name;
  }

  @override
  Future<Workspace> create(String name) async {
    final valid = await _validName(name);
    final id = await _db
        .into(_db.workspaces)
        .insert(WorkspacesCompanion.insert(name: valid));
    final row = await (_db.select(_db.workspaces)
          ..where((w) => w.id.equals(id)))
        .getSingle();
    return _map(row);
  }

  @override
  Future<void> rename(int id, String name) async {
    final valid = await _validName(name, excludeId: id);
    await (_db.update(_db.workspaces)..where((w) => w.id.equals(id))).write(
      WorkspacesCompanion(
        name: Value(valid),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> delete(int id) async {
    final count = (await _db.select(_db.workspaces).get()).length;
    if (count <= 1) {
      throw const WorkspaceException('Hopwire needs at least one workspace.');
    }
    await (_db.delete(_db.workspaces)..where((w) => w.id.equals(id))).go();
  }

  @override
  Future<int?> getSelectedId() async {
    final row = await (_db.select(_db.appSettings)
          ..where((s) => s.key.equals(SettingKeys.currentWorkspaceId)))
        .getSingleOrNull();
    return row == null ? null : int.tryParse(row.value);
  }

  @override
  Future<void> setSelectedId(int id) {
    return _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: SettingKeys.currentWorkspaceId,
            value: id.toString(),
          ),
        );
  }
}
