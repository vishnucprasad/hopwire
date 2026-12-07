import 'package:hopwire/core/database/app_database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database_provider.g.dart';

// The single app-wide database. Opened lazily on first read; repositories
// receive it through `ref.watch(appDatabaseProvider)`.
//
// Tests override it:
// `appDatabaseProvider.overrideWithValue(AppDatabase(NativeDatabase.memory()))`
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
}
