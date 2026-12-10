import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/data/drift_endpoint_repository.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/scenarios/data/drift_scenario_repository.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';

void main() {
  late AppDatabase db;
  late DriftEndpointRepository endpoints;
  late DriftScenarioRepository repo;
  late Endpoint endpoint;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    endpoints = DriftEndpointRepository(db);
    repo = DriftScenarioRepository(db);

    final ws = (await db.select(db.workspaces).getSingle()).id;
    final created = await endpoints.create(
      workspaceId: ws,
      method: HttpMethod.get,
      path: '/api/products',
    );
    // Give the endpoint a recognizable default response.
    endpoint = await endpoints.save(
      created.copyWith(
        statusCode: 201,
        delayMs: 40,
        responseBody: '{"default": true}',
        responseHeaders: const [KeyValueItem(name: 'X-Default', value: '1')],
      ),
    );
  });
  tearDown(() => db.close());

  Matcher scenarioError(String text) => throwsA(
        isA<ScenarioException>()
            .having((e) => e.message, 'message', contains(text)),
      );

  Future<Scenario> create(String name, {int? endpointId}) =>
      repo.create(endpointId: endpointId ?? endpoint.id, name: name);

  group('create', () {
    test('copies the endpoint default response when nothing is given',
        () async {
      final s = await create('Success');

      expect(s.statusCode, 201);
      expect(s.delayMs, 40);
      expect(s.responseBody, '{"default": true}');
      expect(s.contentType, 'application/json');
      expect(s.headers.single.name, 'X-Default');
      expect(s.isActive, isFalse);
    });

    test('explicit values override the defaults', () async {
      final s = await repo.create(
        endpointId: endpoint.id,
        name: 'Server Error',
        description: 'Boom',
        statusCode: 500,
        delayMs: 120,
        responseBody: '{"error": "x"}',
        headers: const [],
      );

      expect(s.statusCode, 500);
      expect(s.delayMs, 120);
      expect(s.description, 'Boom');
      expect(s.responseBody, '{"error": "x"}');
      expect(s.headers, isEmpty);
    });

    test('trims the name', () async {
      expect((await create('  Empty  ')).name, 'Empty');
    });

    test('rejects empty names', () async {
      expect(() => create('  '), scenarioError('Enter'));
    });

    test('rejects duplicate names on one endpoint, ignoring case', () async {
      await create('Success');
      expect(() => create('SUCCESS'), scenarioError('already exists'));
    });

    test('allows the same name on another endpoint', () async {
      final other = await endpoints.create(
        workspaceId: endpoint.workspaceId,
        method: HttpMethod.post,
        path: '/api/products',
      );
      await create('Success');
      await create('Success', endpointId: other.id); // must not throw
    });

    test('fails for an endpoint that does not exist', () async {
      expect(() => create('X', endpointId: 9999), scenarioError('no longer'));
    });
  });

  group('save', () {
    test('persists fields and replaces headers', () async {
      final s = await create('Custom');
      final saved = await repo.save(
        s.copyWith(
          name: 'Slow Network',
          description: 'Very slow',
          statusCode: 200,
          delayMs: 2400,
          contentType: 'application/json; charset=utf-8',
          responseBody: '{"slow": true}',
          headers: const [
            KeyValueItem(name: 'A', value: '1'),
            KeyValueItem(name: 'B', value: '2', enabled: false),
            KeyValueItem(name: '  '), // blank editor row
          ],
        ),
      );

      expect(saved.name, 'Slow Network');
      expect(saved.delayMs, 2400);
      expect(saved.headers.map((h) => h.name), ['A', 'B']);
      expect(saved.headers[1].enabled, isFalse);

      final again = await repo.save(
        saved.copyWith(headers: const [KeyValueItem(name: 'C')]),
      );
      expect(again.headers.map((h) => h.name), ['C']);
    });

    test('keeping the same name is allowed', () async {
      final s = await create('Success');
      await repo.save(s.copyWith(statusCode: 202)); // must not throw
    });

    test('cannot take another scenario\'s name', () async {
      await create('Success');
      final b = await create('Other');
      expect(
        () => repo.save(b.copyWith(name: 'success')),
        scenarioError('already exists'),
      );
    });

    test('validates status code, delay and content type', () async {
      final s = await create('Success');
      expect(() => repo.save(s.copyWith(statusCode: 99)), scenarioError('Status'));
      expect(() => repo.save(s.copyWith(delayMs: -1)), scenarioError('Delay'));
      expect(
        () => repo.save(s.copyWith(contentType: ' ')),
        scenarioError('content type'),
      );
    });

    test('a failed save changes nothing', () async {
      final s = await create('Success');
      await repo.save(s.copyWith(headers: const [KeyValueItem(name: 'Keep')]));

      await expectLater(
        () => repo.save(s.copyWith(statusCode: 99, headers: const [])),
        throwsA(isA<ScenarioException>()),
      );

      final stored = (await repo.getById(s.id))!;
      expect(stored.statusCode, 201);
      expect(stored.headers.single.name, 'Keep');
    });

    test('does not change which scenario is active', () async {
      final s = await create('Success');
      await repo.setActive(s.id);

      final saved = await repo.save(s.copyWith(isActive: false, statusCode: 202));

      expect(saved.isActive, isTrue);
    });

    test('saving a deleted scenario throws', () async {
      final s = await create('Success');
      await repo.delete(s.id);
      expect(() => repo.save(s), scenarioError('no longer exists'));
    });
  });

  group('active scenario', () {
    test('activating one deactivates the others', () async {
      final a = await create('A');
      final b = await create('B');

      await repo.setActive(a.id);
      await repo.setActive(b.id);

      expect((await repo.getById(a.id))!.isActive, isFalse);
      expect((await repo.getById(b.id))!.isActive, isTrue);
    });

    test('is scoped to one endpoint', () async {
      final other = await endpoints.create(
        workspaceId: endpoint.workspaceId,
        method: HttpMethod.post,
        path: '/api/orders',
      );
      final a = await create('A');
      final x = await create('X', endpointId: other.id);

      await repo.setActive(a.id);
      await repo.setActive(x.id);

      expect((await repo.getById(a.id))!.isActive, isTrue);
      expect((await repo.getById(x.id))!.isActive, isTrue);
    });

    test('clearActive leaves none active', () async {
      final a = await create('A');
      await repo.setActive(a.id);

      await repo.clearActive(endpoint.id);

      expect((await repo.getById(a.id))!.isActive, isFalse);
    });

    test('activating a missing scenario throws', () async {
      expect(() => repo.setActive(9999), scenarioError('no longer exists'));
    });
  });

  group('duplicate', () {
    test('makes an inactive copy with a unique name and the same data',
        () async {
      final s = await create('Success');
      await repo.setActive(s.id);

      final c1 = await repo.duplicate(s.id);
      final c2 = await repo.duplicate(s.id);

      expect(c1.name, 'Success (copy)');
      expect(c2.name, 'Success (copy) 2');
      expect(c1.isActive, isFalse);
      expect(c1.statusCode, s.statusCode);
      expect(c1.headers.single.name, 'X-Default');
    });
  });

  group('list and delete', () {
    test('summaries come in creation order', () async {
      await create('First');
      await create('Second');
      await create('Third');

      final list = await repo.watchSummaries(endpoint.id).first;

      expect(list.map((s) => s.name), ['First', 'Second', 'Third']);
    });

    test('delete removes the scenario and its headers only', () async {
      final a = await create('A');
      await create('B');

      await repo.delete(a.id);

      expect(await repo.getById(a.id), isNull);
      expect((await repo.watchSummaries(endpoint.id).first).single.name, 'B');
      // B's copy of the default header is still there; A's is gone.
      expect(await db.select(db.scenarioHeaders).get(), hasLength(1));
    });

    test('deleting the endpoint deletes its scenarios and headers', () async {
      await create('A');
      await create('B');

      await endpoints.delete(endpoint.id);

      expect(await db.select(db.scenarios).get(), isEmpty);
      expect(await db.select(db.scenarioHeaders).get(), isEmpty);
    });
  });

  test('duplicating an endpoint copies its scenarios and active flag',
      () async {
    final a = await create('A');
    await create('B');
    await repo.setActive(a.id);

    final copy = await endpoints.duplicate(endpoint.id);
    final list = await repo.watchSummaries(copy.id).first;

    expect(list.map((s) => s.name), ['A', 'B']);
    expect(list.first.isActive, isTrue);
    expect(list.last.isActive, isFalse);

    // The copies are independent of the originals.
    expect(list.first.id, isNot(a.id));
    final copiedFull = (await repo.getById(list.first.id))!;
    expect(copiedFull.headers.single.name, 'X-Default');
  });
}
