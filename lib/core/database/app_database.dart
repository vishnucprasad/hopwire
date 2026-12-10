import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:hopwire/app/config/app_config.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/core/database/tables.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Workspaces,
    Endpoints,
    EndpointKeyValues,
    Scenarios,
    ScenarioHeaders,
    RequestHistoryEntries,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Use for tests with an in-memory executor:
  /// `AppDatabase(NativeDatabase.memory())`.
  AppDatabase(super.executor);

  /// Opens the on-disk database in the OS application-support directory
  /// (e.g. `~/.local/share/<app>/hopwire.sqlite` on Linux).
  factory AppDatabase.open() {
    return AppDatabase(
      driftDatabase(
        name: 'hopwire',
        native: DriftNativeOptions(
          databasePath: () async {
            final dir = await getApplicationSupportDirectory();
            return p.join(dir.path, 'hopwire.sqlite');
          },
        ),
      ),
    );
  }

  /// Bump when the schema changes and add a step to [onUpgrade].
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          // First run: the app always needs one workspace to work in.
          await into(workspaces).insert(
            WorkspacesCompanion.insert(name: AppConfig.defaultWorkspaceName),
          );
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // v2: per-endpoint bearer-token authentication.
            await m.addColumn(endpoints, endpoints.authType);
            await m.addColumn(endpoints, endpoints.authToken);
          }
          if (from < 3) {
            // v3: scenarios get a description, a content type and headers.
            await m.addColumn(scenarios, scenarios.description);
            await m.addColumn(scenarios, scenarios.contentType);
            await m.createTable(scenarioHeaders);
          }
        },
        beforeOpen: (details) async {
          // SQLite ignores foreign keys (and ON DELETE CASCADE) unless this
          // is enabled on every connection.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
