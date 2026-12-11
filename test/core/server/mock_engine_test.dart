import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/mock_engine.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';

const engine = MockEngine();

ServerRequest get(String path, {Map<String, String> headers = const {}}) =>
    ServerRequest(method: 'GET', path: path, headers: headers);

String? header(EngineResponse r, String name) => r.headers
    .where((h) => h.name.toLowerCase() == name.toLowerCase())
    .map((h) => h.value)
    .firstOrNull;

Map<String, dynamic> json(EngineResponse r) =>
    jsonDecode(r.body) as Map<String, dynamic>;

void main() {
  final table = RouteTable([
    const ServerRoute(
      endpointId: 1,
      method: 'GET',
      path: '/api/products',
      statusCode: 200,
      delayMs: 30,
      body: '{"items": []}',
      headers: [ServerHeader('X-Total', '0')],
    ),
    const ServerRoute(
      endpointId: 2,
      method: 'GET',
      path: '/api/secret',
      requiresBearer: true,
      bearerToken: 's3cret',
    ),
    const ServerRoute(
      endpointId: 3,
      method: 'POST',
      path: '/api/orders',
      statusCode: 201,
      requiredHeaders: [ServerHeader('X-Api-Key', '')],
      expectedBody: '{"sku": "x", "qty": 1}',
    ),
    ServerRoute(
      endpointId: 4,
      method: 'GET',
      path: '/api/flaky',
      scenarios: const [
        ServerScenario(
          name: 'Server Error',
          statusCode: 500,
          delayMs: 120,
          contentType: 'application/json',
          body: '{"error": "boom"}',
          isActive: true,
        ),
      ],
    ),
  ]);

  group('served responses', () {
    test('returns the default response with its headers and delay', () {
      final r = engine.handle(get('/api/products'), table);

      expect(r.outcome, RequestOutcome.served);
      expect(r.statusCode, 200);
      expect(r.body, '{"items": []}');
      expect(r.delay, const Duration(milliseconds: 30));
      expect(r.endpointId, 1);
      expect(header(r, 'X-Total'), '0');
      expect(header(r, 'Content-Type'), 'application/json');
    });

    test('labels the response with the scenario that produced it', () {
      expect(header(engine.handle(get('/api/products'), table), 'X-Hopwire-Scenario'),
          'Default');
      expect(header(engine.handle(get('/api/flaky'), table), 'X-Hopwire-Scenario'),
          'Server Error');
    });

    test('an active scenario overrides status, body and delay', () {
      final r = engine.handle(get('/api/flaky'), table);

      expect(r.outcome, RequestOutcome.served);
      expect(r.statusCode, 500);
      expect(r.body, '{"error": "boom"}');
      expect(r.delay, const Duration(milliseconds: 120));
      expect(r.scenarioName, 'Server Error');
    });

    test('a served 5xx is still a "served" outcome', () {
      // The endpoint was matched and answered as configured.
      expect(engine.handle(get('/api/flaky'), table).outcome,
          RequestOutcome.served);
    });
  });

  group('routing errors', () {
    test('unknown path → 404 JSON error, no delay', () {
      final r = engine.handle(get('/nope'), table);

      expect(r.outcome, RequestOutcome.notFound);
      expect(r.statusCode, 404);
      expect(r.delay, Duration.zero);
      expect(r.endpointId, isNull);
      expect(json(r)['error'], 'not_found');
      expect(json(r)['message'], contains('GET /nope'));
      expect(header(r, 'Content-Type'), 'application/json');
      expect(header(r, 'X-Hopwire-Error'), 'not_found');
    });

    test('known path, wrong method → 405 with Allow', () {
      final r = engine.handle(
        ServerRequest(method: 'DELETE', path: '/api/products'),
        table,
      );

      expect(r.outcome, RequestOutcome.methodNotAllowed);
      expect(r.statusCode, 405);
      expect(header(r, 'Allow'), 'GET');
      expect(json(r)['error'], 'method_not_allowed');
    });
  });

  group('validation errors', () {
    test('missing bearer token → 401 with WWW-Authenticate', () {
      final r = engine.handle(get('/api/secret'), table);

      expect(r.outcome, RequestOutcome.unauthorized);
      expect(r.statusCode, 401);
      expect(header(r, 'WWW-Authenticate'), 'Bearer');
      expect(r.endpointId, 2);
      expect(json(r)['error'], 'unauthorized');
    });

    test('wrong token → 401, right token → served', () {
      expect(
        engine
            .handle(get('/api/secret', headers: {'Authorization': 'Bearer no'}), table)
            .statusCode,
        401,
      );
      final ok = engine.handle(
        get('/api/secret', headers: {'Authorization': 'Bearer s3cret'}),
        table,
      );
      expect(ok.outcome, RequestOutcome.served);
      expect(ok.statusCode, 200);
    });

    test('missing header and bad body → 400 listing every problem', () {
      final r = engine.handle(
        ServerRequest(method: 'POST', path: '/api/orders', body: '{"qty": "many"}'),
        table,
      );

      expect(r.outcome, RequestOutcome.invalidRequest);
      expect(r.statusCode, 400);
      expect(r.endpointId, 3);
      final details = (json(r)['details'] as List).cast<String>();
      expect(details.any((d) => d.contains('X-Api-Key')), isTrue);
      expect(details, contains(r'Body $.sku: missing'));
      expect(details, contains(r'Body $.qty: expected number, got string'));
    });

    test('a valid request to the same endpoint is served', () {
      final r = engine.handle(
        ServerRequest(
          method: 'POST',
          path: '/api/orders',
          headers: {'X-Api-Key': 'k'},
          body: '{"sku": "abc", "qty": 2}',
        ),
        table,
      );

      expect(r.outcome, RequestOutcome.served);
      expect(r.statusCode, 201);
    });

    test('rejections are never delayed', () {
      expect(engine.handle(get('/api/secret'), table).delay, Duration.zero);
    });
  });

  test('an empty table answers 404 to everything', () {
    final r = engine.handle(get('/'), RouteTable(const []));
    expect(r.statusCode, 404);
  });
}
