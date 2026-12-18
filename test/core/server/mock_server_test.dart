import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/mock_engine.dart';
import 'package:hopwire/core/server/mock_server.dart';
import 'package:hopwire/core/server/request_log_entry.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';

class Reply {
  Reply(this.status, this.body, this.headers);
  final int status;
  final String body;
  final HttpHeaders headers;

  String? header(String name) => headers.value(name);
  Map<String, dynamic> get json => jsonDecode(body) as Map<String, dynamic>;
}

void main() {
  late MockServer server;

  Future<Reply> send(
    String method,
    String path, {
    Map<String, String> headers = const {},
    String? body,
  }) async {
    final client = HttpClient();
    try {
      final req = await client.openUrl(
        method,
        Uri.parse('http://127.0.0.1:${server.port}$path'),
      );
      headers.forEach(req.headers.set);
      if (body != null) req.write(body);
      final res = await req.close();
      final text = await utf8.decodeStream(res);
      return Reply(res.statusCode, text, res.headers);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> startWith(List<ServerRoute> routes, {int? maxBody}) async {
    server = MockServer(
      routes: RouteTable(routes),
      maxRequestBodyBytes: maxBody ?? 10 * 1024 * 1024,
    );
    await server.start(host: '127.0.0.1', port: 0);
  }

  // Real sockets, even if a Flutter test binding replaced HttpOverrides.
  setUpAll(() => HttpOverrides.global = null);

  // A fresh, unstarted server for every test, so tearDown always has one
  // to dispose. Tests that need routes replace it via startWith().
  setUp(() => server = MockServer());
  tearDown(() async => server.dispose());

  group('serving', () {
    test('serves the default response with status, body and headers',
        () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'GET',
          path: '/api/products',
          statusCode: 201,
          body: '{"items": []}',
          headers: [ServerHeader('X-Total', '0')],
        ),
      ]);

      final r = await send('GET', '/api/products');

      expect(r.status, 201);
      expect(r.body, '{"items": []}');
      expect(r.header('X-Total'), '0');
      expect(r.header('content-type'), contains('application/json'));
      expect(r.header('X-Hopwire-Scenario'), 'Default');
      expect(r.header('server'), 'Hopwire');
    });

    test('unknown path → 404 JSON', () async {
      await startWith(const []);
      final r = await send('GET', '/nope');
      expect(r.status, 404);
      expect(r.json['error'], 'not_found');
    });

    test('wrong method → 405 with Allow', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/x'),
      ]);
      final r = await send('POST', '/x');
      expect(r.status, 405);
      expect(r.header('allow'), 'GET');
    });

    test('bearer auth: 401 without a token, 200 with it', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'GET',
          path: '/secret',
          requiresBearer: true,
          bearerToken: 'abc',
        ),
      ]);

      final denied = await send('GET', '/secret');
      expect(denied.status, 401);
      expect(denied.header('www-authenticate'), 'Bearer');

      final ok = await send('GET', '/secret',
          headers: {'Authorization': 'Bearer abc'});
      expect(ok.status, 200);
    });

    test('validates the request body shape', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'POST',
          path: '/orders',
          statusCode: 201,
          expectedBody: '{"sku": "x"}',
        ),
      ]);

      final bad = await send('POST', '/orders', body: '{"qty": 1}');
      expect(bad.status, 400);
      expect((bad.json['details'] as List).single, contains(r'$.sku'));

      final good = await send('POST', '/orders', body: '{"sku": "abc"}');
      expect(good.status, 201);
    });

    test('204 has no body', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'DELETE',
          path: '/x',
          statusCode: 204,
          body: '{"ignored": true}',
        ),
      ]);
      final r = await send('DELETE', '/x');
      expect(r.status, 204);
      expect(r.body, isEmpty);
    });

    test('Content-Length is the UTF-8 byte length', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/x', body: 'café ☕'),
      ]);
      final r = await send('GET', '/x');
      expect(r.body, 'café ☕');
      expect(r.headers.contentLength, utf8.encode('café ☕').length);
    });

    test('an invalid header name is skipped, the response still works',
        () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'GET',
          path: '/x',
          headers: [ServerHeader('Bad Header', 'x'), ServerHeader('X-Ok', '1')],
        ),
      ]);
      final r = await send('GET', '/x');
      expect(r.status, 200);
      expect(r.header('X-Ok'), '1');
    });

    test('users cannot override Content-Length', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'GET',
          path: '/x',
          body: 'hello',
          headers: [ServerHeader('Content-Length', '999')],
        ),
      ]);
      final r = await send('GET', '/x');
      expect(r.body, 'hello');
      expect(r.headers.contentLength, 5);
    });

    test('a request body over the limit → 413', () async {
      await startWith(
        const [ServerRoute(endpointId: 1, method: 'POST', path: '/x')],
        maxBody: 10,
      );
      final r = await send('POST', '/x', body: 'x' * 200);
      expect(r.status, 413);
      expect(r.json['error'], 'payload_too_large');
    });
  });

  group('delay', () {
    test('waits out the simulated delay', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/slow', delayMs: 200),
      ]);

      final watch = Stopwatch()..start();
      final r = await send('GET', '/slow');
      watch.stop();

      expect(r.status, 200);
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(180));
    });
  });

  group('CORS', () {
    test('every response allows any origin', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/x'),
      ]);
      final ok = await send('GET', '/x');
      final missing = await send('GET', '/missing');
      expect(ok.header('access-control-allow-origin'), '*');
      expect(missing.header('access-control-allow-origin'), '*');
    });

    test('a user-set CORS header is kept', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'GET',
          path: '/x',
          headers: [
            ServerHeader('Access-Control-Allow-Origin', 'https://app.test'),
          ],
        ),
      ]);
      final r = await send('GET', '/x');
      expect(r.header('access-control-allow-origin'), 'https://app.test');
    });

    test('a preflight is answered automatically, echoing requested headers',
        () async {
      await startWith(const []);
      final r = await send('OPTIONS', '/anything', headers: {
        'Origin': 'https://app.test',
        'Access-Control-Request-Method': 'POST',
        'Access-Control-Request-Headers': 'authorization, x-custom',
      });

      expect(r.status, 204);
      expect(r.header('access-control-allow-origin'), '*');
      expect(r.header('access-control-allow-methods'), contains('POST'));
      expect(r.header('access-control-allow-headers'), 'authorization, x-custom');
    });

    test('a user-defined OPTIONS endpoint wins over the automatic answer',
        () async {
      await startWith(const [
        ServerRoute(
          endpointId: 1,
          method: 'OPTIONS',
          path: '/x',
          statusCode: 200,
          body: 'custom',
        ),
      ]);
      final r = await send('OPTIONS', '/x', headers: {
        'Origin': 'https://app.test',
        'Access-Control-Request-Method': 'GET',
      });
      expect(r.status, 200);
      expect(r.body, 'custom');
    });
  });

  group('request log', () {
    test('emits an entry with request and response details', () async {
      await startWith(const [
        ServerRoute(
          endpointId: 7,
          method: 'POST',
          path: '/orders',
          statusCode: 201,
          delayMs: 50,
          body: '{"ok": true}',
        ),
      ]);

      final next = server.requests.first;
      await send('POST', '/orders?debug=1',
          headers: {'X-Trace': 'abc'}, body: '{"sku": "1"}');
      final RequestLogEntry e = await next.timeout(const Duration(seconds: 2));

      expect(e.method, 'POST');
      expect(e.path, '/orders');
      expect(e.queryString, 'debug=1');
      expect(e.requestHeaders['x-trace'], 'abc');
      expect(e.requestBody, '{"sku": "1"}');
      expect(e.statusCode, 201);
      expect(e.responseBody, '{"ok": true}');
      expect(e.responseSizeBytes, 12);
      expect(e.outcome, RequestOutcome.served);
      expect(e.endpointId, 7);
      expect(e.scenarioName, 'Default');
      expect(e.duration.inMilliseconds, greaterThanOrEqualTo(40));
      expect(e.responseHeaders['content-type'], 'application/json');
    });

    test('records errors too', () async {
      await startWith(const []);
      final next = server.requests.first;
      await send('GET', '/nope');
      final e = await next.timeout(const Duration(seconds: 2));

      expect(e.statusCode, 404);
      expect(e.outcome, RequestOutcome.notFound);
      expect(e.endpointId, isNull);
    });

    test('marks preflights so history can hide them', () async {
      await startWith(const []);
      final next = server.requests.first;
      await send('OPTIONS', '/x', headers: {
        'Origin': 'https://a.test',
        'Access-Control-Request-Method': 'GET',
      });
      final e = await next.timeout(const Duration(seconds: 2));
      expect(e.outcome, RequestOutcome.preflight);
    });
  });

  group('lifecycle', () {
    test('reports running state and the bound port', () async {
      server = MockServer();
      expect(server.isRunning, isFalse);
      expect(server.port, isNull);

      await server.start(host: '127.0.0.1', port: 0);

      expect(server.isRunning, isTrue);
      expect(server.port, greaterThan(0));
      expect(server.host, '127.0.0.1');

      await server.stop();
      expect(server.isRunning, isFalse);
      expect(server.port, isNull);
    });

    test('starting twice throws', () async {
      server = MockServer();
      await server.start(host: '127.0.0.1', port: 0);
      expect(
        () => server.start(host: '127.0.0.1', port: 0),
        throwsA(isA<MockServerException>()),
      );
    });

    test('can be stopped and started again', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/x'),
      ]);
      await server.stop();
      await server.start(host: '127.0.0.1', port: 0);
      expect((await send('GET', '/x')).status, 200);
    });

    test('stop is safe when not running', () async {
      server = MockServer();
      await server.stop(); // must not throw
    });

    test('swapping routes while running takes effect immediately', () async {
      await startWith(const []);
      expect((await send('GET', '/x')).status, 404);

      server.routes = RouteTable(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/x'),
      ]);

      expect((await send('GET', '/x')).status, 200);
    });

    test('a port that is already in use gives a clear error', () async {
      server = MockServer();
      await server.start(host: '127.0.0.1', port: 0);
      final taken = server.port!;

      final second = MockServer();
      addTearDown(second.dispose);

      await expectLater(
        second.start(host: '127.0.0.1', port: taken),
        throwsA(
          isA<MockServerException>().having(
            (e) => e.message,
            'message',
            contains('already in use'),
          ),
        ),
      );
      expect(second.isRunning, isFalse);
    });

    test('an out-of-range port is rejected', () async {
      server = MockServer();
      expect(
        () => server.start(host: '127.0.0.1', port: 70000),
        throwsA(isA<MockServerException>()),
      );
    });

    test('stopping drops a request that is waiting out its delay', () async {
      await startWith(const [
        ServerRoute(endpointId: 1, method: 'GET', path: '/slow', delayMs: 5000),
      ]);

      final pending = send('GET', '/slow').then<Object?>((r) => r).catchError(
            (Object e) => e,
          );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await server.stop();

      final result = await pending.timeout(const Duration(seconds: 2));
      expect(result, isNot(isA<Reply>())); // connection was closed, no reply
    });
  });

  group('describeBindError', () {
    String describe(int code) => describeBindError(
          SocketException('bind failed', osError: OSError('os', code)),
          host: '127.0.0.1',
          port: 8080,
        );

    test('address in use, on every platform', () {
      for (final code in [98, 48, 10048]) {
        expect(describe(code), contains('Port 8080 is already in use'));
      }
    });

    test('port held by another server in the same process (no OS code)', () {
      final msg = describeBindError(
        const SocketException(
          'The shared flag to bind() needs to be `true` if binding '
          'multiple times on the same (address, port) combination.',
        ),
        host: '127.0.0.1',
        port: 8080,
      );
      expect(msg, contains('Port 8080 is already in use'));
    });

    test('"Address already in use" text without a known code', () {
      final msg = describeBindError(
        SocketException('bind failed', osError: OSError('Address already in use', 0)),
        host: '127.0.0.1',
        port: 9000,
      );
      expect(msg, contains('Port 9000 is already in use'));
    });

    test('permission denied', () {
      for (final code in [13, 10013]) {
        expect(describe(code), contains('Permission denied'));
      }
    });

    test('address not available', () {
      for (final code in [99, 49, 10049]) {
        expect(describe(code), contains('not available'));
      }
    });

    test('host lookup failure', () {
      final msg = describeBindError(
        const SocketException('Failed host lookup: nope'),
        host: 'nope',
        port: 80,
      );
      expect(msg, contains('Could not resolve the host "nope"'));
    });

    test('unknown errors keep the original text', () {
      final msg = describeBindError(
        SocketException('weird', osError: OSError('boom', 1)),
        host: 'h',
        port: 1,
      );
      expect(msg, contains('boom'));
    });
  });
}
