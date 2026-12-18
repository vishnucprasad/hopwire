import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_store.g.dart';

/// Simple key/value access to the `AppSettings` table. Keys live in
/// `SettingKeys`.
class SettingsStore {
  SettingsStore(this._db);

  final AppDatabase _db;

  /// Null if the key was never saved.
  Future<String?> get(String key) async {
    final row = await (_db.select(_db.appSettings)
          ..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) {
    return _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: key, value: value),
        );
  }
}

@Riverpod(keepAlive: true)
SettingsStore settingsStore(Ref ref) {
  return SettingsStore(ref.watch(appDatabaseProvider));
}
