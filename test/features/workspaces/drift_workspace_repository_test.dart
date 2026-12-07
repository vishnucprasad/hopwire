import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/workspaces/data/drift_workspace_repository.dart';
import 'package:hopwire/features/workspaces/domain/workspace.dart';

void main() {
  late AppDatabase db;
  late DriftWorkspaceRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftWorkspaceRepository(db);
  });
  tearDown(() => db.close());

  Matcher workspaceError(String text) => throwsA(
        isA<WorkspaceException>()
            .having((e) => e.message, 'message', contains(text)),
      );

  test('lists the seeded default workspace', () async {
    final all = await repo.watchAll().first;
    expect(all.map((w) => w.name), ['Default workspace']);
  });

  test('create trims the name and lists the new workspace', () async {
    final created = await repo.create('  Payments API  ');
    expect(created.name, 'Payments API');

    final all = await repo.watchAll().first;
    expect(all.map((w) => w.name), ['Default workspace', 'Payments API']);
  });

  test('create rejects empty names', () async {
    expect(() => repo.create('   '), workspaceError('Enter'));
  });

  test('create rejects names over 80 characters', () async {
    expect(() => repo.create('x' * 81), workspaceError('80'));
  });

  test('create rejects duplicates, ignoring case', () async {
    expect(() => repo.create('DEFAULT WORKSPACE'), workspaceError('exists'));
  });

  test('rename changes the name and bumps updatedAt', () async {
    final ws = await repo.create('Old');
    await repo.rename(ws.id, 'New');

    final all = await repo.watchAll().first;
    final renamed = all.firstWhere((w) => w.id == ws.id);
    expect(renamed.name, 'New');
    expect(renamed.updatedAt.isBefore(ws.updatedAt), isFalse);
  });

  test('rename allows changing only the casing of its own name', () async {
    final ws = await repo.create('payments');
    await repo.rename(ws.id, 'Payments'); // must not throw

    final all = await repo.watchAll().first;
    expect(all.any((w) => w.name == 'Payments'), isTrue);
  });

  test('rename rejects another workspace\'s name', () async {
    final ws = await repo.create('Second');
    expect(
      () => repo.rename(ws.id, 'Default workspace'),
      workspaceError('exists'),
    );
  });

  test('delete refuses to remove the last workspace', () async {
    final only = (await repo.watchAll().first).single;
    expect(() => repo.delete(only.id), workspaceError('at least one'));
  });

  test('delete removes the workspace and its endpoints', () async {
    final extra = await repo.create('Temp');
    await db.into(db.endpoints).insert(
          EndpointsCompanion.insert(
            workspaceId: extra.id,
            method: HttpMethod.get,
            path: '/x',
          ),
        );

    await repo.delete(extra.id);

    final all = await repo.watchAll().first;
    expect(all.any((w) => w.id == extra.id), isFalse);
    expect(await db.select(db.endpoints).get(), isEmpty);
  });

  test('selected workspace id round-trips and can be changed', () async {
    expect(await repo.getSelectedId(), isNull);

    await repo.setSelectedId(7);
    expect(await repo.getSelectedId(), 7);

    await repo.setSelectedId(9);
    expect(await repo.getSelectedId(), 9);
  });
}
