import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/request_validator.dart';
import 'package:hopwire/core/server/server_models.dart';

ServerRequest req({
  Map<String, String> headers = const {},
  String body = '',
  String method = 'GET',
}) =>
    ServerRequest(
      method: method,
      path: '/api/x',
      headers: headers,
      body: body,
    );

ServerRoute route({
  bool bearer = false,
  String token = '',
  List<ServerHeader> required = const [],
  String expectedBody = '',
}) =>
    ServerRoute(
      endpointId: 1,
      method: 'GET',
      path: '/api/x',
      requiresBearer: bearer,
      bearerToken: token,
      requiredHeaders: required,
      expectedBody: expectedBody,
    );

void main() {
  test('a route with no expectations accepts anything', () {
    expect(RequestValidator.validate(route(), req()).isValid, isTrue);
  });

  group('bearer authentication', () {
    test('missing Authorization header → 401', () {
      final r = RequestValidator.validate(route(bearer: true), req());
      expect(r.isValid, isFalse);
      expect(r.statusCode, 401);
      expect(r.failures.single.message, contains('Missing bearer token'));
    });

    test('wrong scheme → 401', () {
      final r = RequestValidator.validate(
        route(bearer: true),
        req(headers: {'Authorization': 'Basic abc'}),
      );
      expect(r.statusCode, 401);
    });

    test('empty configured token accepts any bearer token', () {
      final r = RequestValidator.validate(
        route(bearer: true),
        req(headers: {'Authorization': 'Bearer anything-here'}),
      );
      expect(r.isValid, isTrue);
    });

    test('configured token must match exactly', () {
      final ok = RequestValidator.validate(
        route(bearer: true, token: 'secret'),
        req(headers: {'authorization': 'Bearer secret'}),
      );
      expect(ok.isValid, isTrue);

      final bad = RequestValidator.validate(
        route(bearer: true, token: 'secret'),
        req(headers: {'authorization': 'Bearer Secret'}),
      );
      expect(bad.statusCode, 401);
      expect(bad.failures.single.message, 'Invalid bearer token.');
    });

    test('scheme and header name are case-insensitive', () {
      final r = RequestValidator.validate(
        route(bearer: true, token: 't'),
        req(headers: {'AUTHORIZATION': 'bearer t'}),
      );
      expect(r.isValid, isTrue);
    });

    test('an auth failure hides every other failure', () {
      final r = RequestValidator.validate(
        route(
          bearer: true,
          required: const [ServerHeader('X-Key', '')],
          expectedBody: '{"a": 1}',
        ),
        req(),
      );
      expect(r.failures, hasLength(1));
      expect(r.statusCode, 401);
    });

    test('bearerTokenOf extracts the token', () {
      expect(
        RequestValidator.bearerTokenOf({'authorization': 'Bearer abc.def'}),
        'abc.def',
      );
      expect(RequestValidator.bearerTokenOf({'authorization': 'Bearer'}), isNull);
      expect(RequestValidator.bearerTokenOf(const {}), isNull);
    });
  });

  group('required headers', () {
    test('missing header → 400', () {
      final r = RequestValidator.validate(
        route(required: const [ServerHeader('X-Api-Key', '')]),
        req(),
      );
      expect(r.statusCode, 400);
      expect(r.failures.single.message, contains('Missing required header'));
      expect(r.failures.single.message, contains('X-Api-Key'));
    });

    test('presence is enough when no value is configured', () {
      final r = RequestValidator.validate(
        route(required: const [ServerHeader('X-Api-Key', '')]),
        req(headers: {'x-api-key': 'whatever'}),
      );
      expect(r.isValid, isTrue);
    });

    test('a configured value must match', () {
      final r = RequestValidator.validate(
        route(required: const [ServerHeader('X-Env', 'prod')]),
        req(headers: {'X-Env': 'staging'}),
      );
      expect(r.statusCode, 400);
      expect(r.failures.single.message, contains('must be "prod"'));
    });

    test('header names are case-insensitive', () {
      final r = RequestValidator.validate(
        route(required: const [ServerHeader('X-ENV', 'prod')]),
        req(headers: {'x-env': 'prod'}),
      );
      expect(r.isValid, isTrue);
    });

    test('all failures are reported together', () {
      final r = RequestValidator.validate(
        route(
          required: const [ServerHeader('A', ''), ServerHeader('B', '')],
        ),
        req(),
      );
      expect(r.failures, hasLength(2));
    });

    test('a manual Authorization row is skipped when bearer auth is on', () {
      final r = RequestValidator.validate(
        route(
          bearer: true,
          required: const [ServerHeader('Authorization', 'Bearer other')],
        ),
        req(headers: {'authorization': 'Bearer anything'}),
      );
      expect(r.isValid, isTrue);
    });

    test('a manual Authorization row applies when bearer auth is off', () {
      final r = RequestValidator.validate(
        route(required: const [ServerHeader('Authorization', 'Bearer x')]),
        req(),
      );
      expect(r.statusCode, 400);
    });
  });

  group('expected body', () {
    final shaped = route(expectedBody: '{"email": "a@b.c", "retries": 3}');

    test('a matching body passes, values may differ', () {
      final r = RequestValidator.validate(
        shaped,
        req(method: 'POST', body: '{"email": "x@y.z", "retries": 9}'),
      );
      expect(r.isValid, isTrue);
    });

    test('an empty body fails', () {
      final r = RequestValidator.validate(shaped, req(method: 'POST'));
      expect(r.statusCode, 400);
      expect(r.failures.single.message, contains('required'));
    });

    test('a non-JSON body fails', () {
      final r = RequestValidator.validate(
        shaped,
        req(method: 'POST', body: 'not json'),
      );
      expect(r.failures.single.message, contains('not valid JSON'));
    });

    test('shape problems are listed', () {
      final r = RequestValidator.validate(
        shaped,
        req(method: 'POST', body: '{"retries": "three"}'),
      );
      final messages = r.failures.map((f) => f.message).toList();
      expect(messages, contains(r'Body $.email: missing'));
      expect(messages, contains(r'Body $.retries: expected number, got string'));
    });

    test('an invalid example body disables the check', () {
      final r = RequestValidator.validate(
        route(expectedBody: '{not json'),
        req(method: 'POST', body: 'anything'),
      );
      expect(r.isValid, isTrue);
    });

    test('reports at most 10 mismatches', () {
      final keys = List.generate(15, (i) => '"k$i": 1').join(', ');
      final r = RequestValidator.validate(
        route(expectedBody: '{$keys}'),
        req(method: 'POST', body: '{}'),
      );
      expect(r.failures, hasLength(10));
    });
  });
}
