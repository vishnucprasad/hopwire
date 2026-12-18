import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/core/server/mock_server.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';
import 'package:hopwire/features/endpoints/data/drift_endpoint_repository.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/scenarios/data/drift_scenario_repository.dart';
import 'package:hopwire/features/server/data/drift_route_source.dart';

void main() {
  late AppDatabase db;
  late DriftEndpointRepository endpoints;
  late DriftScenarioRepository scenarios;
  late DriftRouteSource source;
  late int ws;

  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    endpoints = DriftEndpointRepository(db);
    scenarios = DriftScenarioRepository(db);
    source = DriftRouteSource(db);
    ws = (await db.select(db.workspaces).getSingle()).id;
  });
  tearDown(() => db.close());

  Future<Endpoint> create(String path, {HttpMethod method = HttpMethod.get}) =>
      endpoints.create(workspaceId: ws, method: method, path: path);

  Future<void> waitUntil(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final end = DateTime.now().add(timeout);
    while (!condition()) {
      if (DateTime.now().isAfter(end)) fail('Timed out waiting for condition');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  group('loadRoutes', () {
    test('is empty for a workspace without endpoints', () async {
      expect(await source.loadRoutes(ws), isEmpty);
    });

    test('maps the default response', () async {
      final ep = await create('/api/products');
      await endpoints.save(
        ep.copyWith(
          statusCode: 201,
          delayMs: 75,
          responseBody: '{"ok": true}',
        ),
      );

      final route = (await source.loadRoutes(ws)).single;

      expect(route.endpointId, ep.id);
      expect(route.method, 'GET');
      expect(route.path, '/api/products');
      expect(route.statusCode, 201);
      expect(route.delayMs, 75);
      expect(route.contentType, 'application/json');
      expect(route.body, '{"ok": true}');
      expect(route.scenarios, isEmpty);
    });

    test('skips disabled endpoints', () async {
      final a = await create('/a');
      await create('/b');
      await endpoints.setEnabled(a.id, false);

      final routes = await source.loadRoutes(ws);

      expect(routes.map((r) => r.path), ['/b']);
    });

    test('only returns the requested workspace', () async {
      await create('/mine');
      final other = await db
          .into(db.workspaces)
          .insert(WorkspacesCompanion.insert(name: 'Other'));
      await endpoints.create(
        workspaceId: other,
        method: HttpMethod.get,
        path: '/theirs',
      );

      expect((await source.loadRoutes(ws)).map((r) => r.path), ['/mine']);
      expect((await source.loadRoutes(other)).map((r) => r.path), ['/theirs']);
    });

    test('is sorted by path then method', () async {
      await create('/b');
      await create('/a', method: HttpMethod.post);
      await create('/a');

      final routes = await source.loadRoutes(ws);

      expect(
        routes.map((r) => '${r.method} ${r.path}'),
        ['GET /a', 'POST /a', 'GET /b'],
      );
    });

    test('maps enabled response headers and required request headers only',
        () async {
      final ep = await create('/x');
      await endpoints.save(
        ep.copyWith(
          responseHeaders: const [
            KeyValueItem(name: 'X-On', value: '1'),
            KeyValueItem(name: 'X-Off', value: '2', enabled: false),
          ],
          requestHeaders: const [
            KeyValueItem(name: 'X-Key', value: 'abc'),
            KeyValueItem(name: 'X-Skip', value: '', enabled: false),
          ],
          queryParams: const [KeyValueItem(name: 'page', value: '1')],
        ),
      );

      final route = (await source.loadRoutes(ws)).single;

      expect(route.headers.map((h) => h.name), ['X-On']);
      expect(route.headers.single.value, '1');
      expect(route.requiredHeaders.map((h) => h.name), ['X-Key']);
      expect(route.requiredHeaders.single.value, 'abc');
    });

    test('maps bearer authentication', () async {
      final none = await create('/open');
      final secured = await create('/secure');
      await endpoints.save(
        secured.copyWith(authType: AuthType.bearer, authToken: 'tok'),
      );
      final anyToken = await create('/any');
      await endpoints.save(anyToken.copyWith(authType: AuthType.bearer));

      final byPath = {
        for (final r in await source.loadRoutes(ws)) r.path: r,
      };

      expect(byPath['/open']!.requiresBearer, isFalse);
      expect(byPath['/secure']!.requiresBearer, isTrue);
      expect(byPath['/secure']!.bearerToken, 'tok');
      expect(byPath['/any']!.requiresBearer, isTrue);
      expect(byPath['/any']!.bearerToken, '');
      expect(none.id, byPath['/open']!.endpointId);
    });

    test('maps the expected request body', () async {
      final ep = await create('/orders', method: HttpMethod.post);
      await endpoints.save(ep.copyWith(expectedRequestBody: '{"sku": "x"}'));

      expect((await source.loadRoutes(ws)).single.expectedBody, '{"sku": "x"}');
    });

    test('maps scenarios with their active flag and enabled headers',
        () async {
      final ep = await create('/x');
      await scenarios.create(endpointId: ep.id, name: 'Success');
      final failing = await scenarios.create(
        endpointId: ep.id,
        name: 'Server Error',
        statusCode: 500,
        delayMs: 120,
        responseBody: '{"error": "boom"}',
        headers: const [
          KeyValueItem(name: 'X-Err', value: '1'),
          KeyValueItem(name: 'X-Off', value: '2', enabled: false),
        ],
      );
      await scenarios.setActive(failing.id);

      final route = (await source.loadRoutes(ws)).single;

      expect(route.scenarios.map((s) => s.name), ['Success', 'Server Error']);
      expect(route.scenarios.map((s) => s.isActive), [false, true]);
      final error = route.scenarios.last;
      expect(error.statusCode, 500);
      expect(error.delayMs, 120);
      expect(error.body, '{"error": "boom"}');
      expect(error.headers.map((h) => h.name), ['X-Err']);
    });
  });

  group('watchRoutes', () {
    test('emits now, then again after every relevant change', () async {
      final emissions = <List<ServerRoute>>[];
      final sub = source.watchRoutes(ws).listen(emissions.add);
      addTearDown(sub.cancel);

      await waitUntil(() => emissions.isNotEmpty);
      expect(emissions.last, isEmpty);

      final ep = await create('/x');
      await waitUntil(() => emissions.last.length == 1);

      await endpoints.save(ep.copyWith(statusCode: 404));
      await waitUntil(() => emissions.last.single.statusCode == 404);

      final sc = await scenarios.create(endpointId: ep.id, name: 'Down');
      await waitUntil(() => emissions.last.single.scenarios.length == 1);

      await scenarios.setActive(sc.id);
      await waitUntil(() => emissions.last.single.scenarios.single.isActive);

      await endpoints.setEnabled(ep.id, false);
      await waitUntil(() => emissions.last.isEmpty);
    });
  });

  group('end to end: database → engine → live server', () {
    Future<(int, String)> get(MockServer server, String path) async {
      final client = HttpClient();
      try {
        final req = await client.getUrl(
          Uri.parse('http://127.0.0.1:${server.port}$path'),
        );
        final res = await req.close();
        return (res.statusCode, await utf8.decodeStream(res));
      } finally {
        client.close(force: true);
      }
    }

    Future<void> pollUntil(
      Future<bool> Function() check, {
      Duration timeout = const Duration(seconds: 3),
    }) async {
      final end = DateTime.now().add(timeout);
      while (!await check()) {
        if (DateTime.now().isAfter(end)) fail('Timed out waiting for server');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('a running server follows edits, scenarios and enabling', () async {
      final ep = await create('/api/products');
      final saved = await endpoints.save(ep.copyWith(responseBody: '{"v": 1}'));

      final server = MockServer();
      await server.start(host: '127.0.0.1', port: 0);
      addTearDown(server.dispose);
      final sub = source
          .watchRoutes(ws)
          .listen((routes) => server.routes = RouteTable(routes));
      addTearDown(sub.cancel);

      await pollUntil(() async => (await get(server, '/api/products')).$1 == 200);
      expect((await get(server, '/api/products')).$2, '{"v": 1}');

      // Edit the endpoint.
      await endpoints.save(saved.copyWith(responseBody: '{"v": 2}'));
      await pollUntil(
        () async => (await get(server, '/api/products')).$2 == '{"v": 2}',
      );

      // Activate a failing scenario.
      final down = await scenarios.create(
        endpointId: ep.id,
        name: 'Down',
        statusCode: 503,
        responseBody: '{"down": true}',
      );
      await scenarios.setActive(down.id);
      await pollUntil(
        () async => (await get(server, '/api/products')).$1 == 503,
      );
      expect((await get(server, '/api/products')).$2, '{"down": true}');

      // Deactivate: back to the default response.
      await scenarios.clearActive(ep.id);
      await pollUntil(
        () async => (await get(server, '/api/products')).$1 == 200,
      );

      // Disable the endpoint: it disappears.
      await endpoints.setEnabled(ep.id, false);
      await pollUntil(
        () async => (await get(server, '/api/products')).$1 == 404,
      );
    });

    test('bearer auth configured in the app is enforced by the server',
        () async {
      final ep = await create('/secret');
      await endpoints.save(
        ep.copyWith(authType: AuthType.bearer, authToken: 'letmein'),
      );

      final server = MockServer(
        routes: RouteTable(await source.loadRoutes(ws)),
      );
      await server.start(host: '127.0.0.1', port: 0);
      addTearDown(server.dispose);

      expect((await get(server, '/secret')).$1, 401);

      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final req = await client
          .getUrl(Uri.parse('http://127.0.0.1:${server.port}/secret'));
      req.headers.set('Authorization', 'Bearer letmein');
      final res = await req.close();
      await res.drain<void>();
      expect(res.statusCode, 200);
    });
  });
}
