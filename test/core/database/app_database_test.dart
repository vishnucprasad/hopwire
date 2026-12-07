import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> workspaceId() async {
    final rows =
        await (db.select(db.workspaces)
              ..orderBy([(w) => OrderingTerm.asc(w.id)])
              ..limit(1))
            .get();
    return rows.first.id;
  }

  Future<int> addEndpoint(int ws, {String path = '/api/products'}) {
    return db
        .into(db.endpoints)
        .insert(
          EndpointsCompanion.insert(
            workspaceId: ws,
            method: HttpMethod.get,
            path: path,
          ),
        );
  }

  test('first run seeds one default workspace', () async {
    final all = await db.select(db.workspaces).get();
    expect(all, hasLength(1));
    expect(all.single.name, 'Default workspace');
  });

  test('endpoint defaults: 200, no delay, JSON, enabled', () async {
    final id = await addEndpoint(await workspaceId());
    final ep = await (db.select(
      db.endpoints,
    )..where((e) => e.id.equals(id))).getSingle();

    expect(ep.statusCode, 200);
    expect(ep.delayMs, 0);
    expect(ep.contentType, 'application/json');
    expect(ep.responseBody, '{}');
    expect(ep.enabled, isTrue);
    expect(ep.method, HttpMethod.get);
  });

  test('same method + path twice in one workspace is rejected', () async {
    final ws = await workspaceId();
    await addEndpoint(ws);
    expect(() => addEndpoint(ws), throwsException);
  });

  test('same route is allowed in a different workspace', () async {
    final first = await workspaceId(); // read before adding a second one
    final other = await db
        .into(db.workspaces)
        .insert(WorkspacesCompanion.insert(name: 'Other'));

    await addEndpoint(first);
    await addEndpoint(other); // must not throw
  });

  test(
    'deleting an endpoint cascades to its key-values and scenarios',
    () async {
      final ep = await addEndpoint(await workspaceId());
      await db
          .into(db.endpointKeyValues)
          .insert(
            EndpointKeyValuesCompanion.insert(
              endpointId: ep,
              kind: KeyValueKind.responseHeader,
              name: 'Content-Type',
            ),
          );
      await db
          .into(db.scenarios)
          .insert(
            ScenariosCompanion.insert(endpointId: ep, name: 'Server error'),
          );

      await (db.delete(db.endpoints)..where((e) => e.id.equals(ep))).go();

      expect(await db.select(db.endpointKeyValues).get(), isEmpty);
      expect(await db.select(db.scenarios).get(), isEmpty);
    },
  );

  test(
    'deleting an endpoint keeps its history, with the link cleared',
    () async {
      final ws = await workspaceId();
      final ep = await addEndpoint(ws);
      await db
          .into(db.requestHistoryEntries)
          .insert(
            RequestHistoryEntriesCompanion.insert(
              source: RequestSource.server,
              method: 'GET',
              path: '/api/products',
              statusCode: 200,
              durationMs: 14,
              endpointId: Value(ep),
              workspaceId: Value(ws),
            ),
          );

      await (db.delete(db.endpoints)..where((e) => e.id.equals(ep))).go();

      final entry = await db.select(db.requestHistoryEntries).getSingle();
      expect(entry.endpointId, isNull);
      expect(entry.workspaceId, ws);
    },
  );
}
