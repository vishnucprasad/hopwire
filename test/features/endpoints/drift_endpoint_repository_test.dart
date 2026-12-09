import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/data/drift_endpoint_repository.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';

void main() {
  late AppDatabase db;
  late DriftEndpointRepository repo;
  late int ws; // the seeded default workspace

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftEndpointRepository(db);
    ws = (await db.select(db.workspaces).getSingle()).id;
  });
  tearDown(() => db.close());

  Matcher endpointError(String text) => throwsA(
        isA<EndpointException>()
            .having((e) => e.message, 'message', contains(text)),
      );

  Future<Endpoint> create([String path = '/api/products']) =>
      repo.create(workspaceId: ws, method: HttpMethod.get, path: path);

  group('create', () {
    test('applies defaults and normalizes the path', () async {
      final e = await create('api/products/');

      expect(e.path, '/api/products');
      expect(e.statusCode, 200);
      expect(e.delayMs, 0);
      expect(e.contentType, 'application/json');
      expect(e.responseBody, '{}');
      expect(e.enabled, isTrue);
      expect(e.queryParams, isEmpty);
    });

    test('rejects invalid paths', () async {
      expect(() => create('/api/my products'), endpointError('spaces'));
      expect(() => create('/api?x=1'), endpointError('Request tab'));
    });

    test('rejects a duplicate method + path in the same workspace', () async {
      await create();
      expect(() => create('/api/products/'), endpointError('already exists'));
    });

    test('allows the same path with a different method', () async {
      await create();
      await repo.create(
        workspaceId: ws,
        method: HttpMethod.post,
        path: '/api/products',
      ); // must not throw
    });
  });

  group('save', () {
    test('persists fields and key-value lists in order', () async {
      final e = await create();
      final saved = await repo.save(
        e.copyWith(
          name: '  List products ',
          description: 'Paged list',
          statusCode: 201,
          delayMs: 250,
          contentType: 'application/json; charset=utf-8',
          responseBody: '{"ok": true}',
          expectedRequestBody: '{"q": "x"}',
          queryParams: const [
            KeyValueItem(name: 'page', value: '1'),
            KeyValueItem(name: 'limit', value: '20', enabled: false),
          ],
          requestHeaders: const [
            KeyValueItem(name: 'Authorization', value: 'Bearer x'),
          ],
          responseHeaders: const [
            KeyValueItem(name: 'Cache-Control', value: 'no-store'),
            KeyValueItem(name: 'X-Total', value: '24', description: 'count'),
          ],
        ),
      );

      expect(saved.name, 'List products');
      expect(saved.statusCode, 201);
      expect(saved.delayMs, 250);
      expect(saved.expectedRequestBody, '{"q": "x"}');
      expect(saved.queryParams.map((k) => k.name), ['page', 'limit']);
      expect(saved.queryParams[1].enabled, isFalse);
      expect(saved.requestHeaders.single.name, 'Authorization');
      expect(saved.responseHeaders.map((k) => k.name), [
        'Cache-Control',
        'X-Total',
      ]);
      expect(saved.responseHeaders[1].description, 'count');
    });

    test('drops blank-name rows and replaces old rows on each save', () async {
      final e = await create();
      var saved = await repo.save(
        e.copyWith(
          responseHeaders: const [
            KeyValueItem(name: 'A'),
            KeyValueItem(name: 'B'),
            KeyValueItem(name: '   '), // blank editor row
          ],
        ),
      );
      expect(saved.responseHeaders.map((k) => k.name), ['A', 'B']);

      saved = await repo.save(
        saved.copyWith(responseHeaders: const [KeyValueItem(name: 'C')]),
      );
      expect(saved.responseHeaders.map((k) => k.name), ['C']);
    });

    test('an empty expected body is stored as none', () async {
      final e = await create();
      final saved = await repo.save(e.copyWith(expectedRequestBody: '   '));
      expect(saved.expectedRequestBody, '');
    });

    test('saving without changing the route is allowed', () async {
      final e = await create();
      await repo.save(e.copyWith(statusCode: 404)); // must not throw
    });

    test('cannot move onto another endpoint\'s route', () async {
      await create('/a');
      final b = await create('/b');
      expect(
        () => repo.save(b.copyWith(path: '/a')),
        endpointError('already exists'),
      );
    });

    test('validates status code, delay and content type', () async {
      final e = await create();
      expect(() => repo.save(e.copyWith(statusCode: 99)), endpointError('Status'));
      expect(() => repo.save(e.copyWith(delayMs: -5)), endpointError('Delay'));
      expect(
        () => repo.save(e.copyWith(contentType: '  ')),
        endpointError('content type'),
      );
    });

    test('a failed save leaves stored data untouched', () async {
      final e = await create();
      final good = await repo.save(
        e.copyWith(responseHeaders: const [KeyValueItem(name: 'Keep')]),
      );

      await expectLater(
        () => repo.save(good.copyWith(statusCode: 99)),
        throwsA(isA<EndpointException>()),
      );

      final stored = (await repo.getById(good.id))!;
      expect(stored.statusCode, 200);
      expect(stored.responseHeaders.single.name, 'Keep');
    });

    test('saving a deleted endpoint throws', () async {
      final e = await create();
      await repo.delete(e.id);
      expect(() => repo.save(e), endpointError('no longer exists'));
    });
  });

  group('duplicate', () {
    test('copies fields and key-values to a free path', () async {
      final e = await create();
      await repo.save(
        e.copyWith(
          name: 'List',
          statusCode: 202,
          responseHeaders: const [KeyValueItem(name: 'X-A', value: '1')],
        ),
      );

      final copy = await repo.duplicate(e.id);

      expect(copy.id, isNot(e.id));
      expect(copy.path, '/api/products-copy');
      expect(copy.name, 'List (copy)');
      expect(copy.statusCode, 202);
      expect(copy.responseHeaders.single.name, 'X-A');
    });

    test('keeps finding free paths', () async {
      final e = await create();
      final c1 = await repo.duplicate(e.id);
      final c2 = await repo.duplicate(e.id);

      expect(c1.path, '/api/products-copy');
      expect(c2.path, '/api/products-copy-2');
    });
  });

  group('authentication', () {
    test('defaults to None with an empty token', () async {
      final e = await create();
      expect(e.authType, AuthType.none);
      expect(e.authToken, '');
    });

    test('saves bearer auth and trims the token', () async {
      final e = await create();
      final saved = await repo.save(
        e.copyWith(authType: AuthType.bearer, authToken: '  secret-token  '),
      );

      expect(saved.authType, AuthType.bearer);
      expect(saved.authToken, 'secret-token');

      final stored = (await repo.getById(e.id))!;
      expect(stored.authType, AuthType.bearer);
      expect(stored.authToken, 'secret-token');
    });

    test('rejects a token containing spaces', () async {
      final e = await create();
      expect(
        () => repo.save(
          e.copyWith(authType: AuthType.bearer, authToken: 'two words'),
        ),
        endpointError('spaces'),
      );
    });

    test('ignores the token text when authentication is None', () async {
      final e = await create();
      await repo.save(
        e.copyWith(authType: AuthType.none, authToken: 'two words'),
      ); // must not throw
    });

    test('duplicate keeps the authentication settings', () async {
      final e = await create();
      await repo.save(
        e.copyWith(authType: AuthType.bearer, authToken: 'abc'),
      );

      final copy = await repo.duplicate(e.id);

      expect(copy.authType, AuthType.bearer);
      expect(copy.authToken, 'abc');
    });
  });

  test('setEnabled toggles the endpoint', () async {
    final e = await create();
    await repo.setEnabled(e.id, false);
    expect((await repo.getById(e.id))!.enabled, isFalse);
    await repo.setEnabled(e.id, true);
    expect((await repo.getById(e.id))!.enabled, isTrue);
  });

  test('delete removes the endpoint and its key-values', () async {
    final e = await create();
    await repo.save(
      e.copyWith(responseHeaders: const [KeyValueItem(name: 'X')]),
    );

    await repo.delete(e.id);

    expect(await repo.getById(e.id), isNull);
    expect(await db.select(db.endpointKeyValues).get(), isEmpty);
  });

  test('watchSummaries is scoped to the workspace and sorted', () async {
    final other = await db
        .into(db.workspaces)
        .insert(WorkspacesCompanion.insert(name: 'Other'));
    await create('/b');
    await create('/a');
    await repo.create(workspaceId: other, method: HttpMethod.get, path: '/z');

    final list = await repo.watchSummaries(ws).first;

    expect(list.map((s) => s.path), ['/a', '/b']);
    expect(list.first.displayName, 'GET /a');
  });
}
