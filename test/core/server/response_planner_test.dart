import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/response_planner.dart';
import 'package:hopwire/core/server/server_models.dart';

ServerScenario scenario(
  String name, {
  bool active = false,
  int status = 200,
  int delay = 0,
  String body = '{}',
  List<ServerHeader> headers = const [],
}) =>
    ServerScenario(
      name: name,
      statusCode: status,
      delayMs: delay,
      contentType: 'application/json',
      body: body,
      headers: headers,
      isActive: active,
    );

String? header(PlannedResponse r, String name) => r.headers
    .where((h) => h.name.toLowerCase() == name.toLowerCase())
    .map((h) => h.value)
    .firstOrNull;

void main() {
  test('uses the default response when no scenario is active', () {
    final plan = ResponsePlanner.plan(
      ServerRoute(
        endpointId: 1,
        method: 'GET',
        path: '/x',
        statusCode: 201,
        delayMs: 40,
        body: '{"default": true}',
        scenarios: [scenario('Unused', status: 500)],
      ),
    );

    expect(plan.statusCode, 201);
    expect(plan.delay, const Duration(milliseconds: 40));
    expect(plan.body, '{"default": true}');
    expect(plan.scenarioName, 'Default');
  });

  test('the active scenario replaces the whole response', () {
    final plan = ResponsePlanner.plan(
      ServerRoute(
        endpointId: 1,
        method: 'GET',
        path: '/x',
        statusCode: 200,
        body: '{"default": true}',
        headers: const [ServerHeader('X-Default', '1')],
        scenarios: [
          scenario('Success'),
          scenario(
            'Server Error',
            active: true,
            status: 500,
            delay: 120,
            body: '{"error": "boom"}',
            headers: const [ServerHeader('X-Scenario', 'yes')],
          ),
        ],
      ),
    );

    expect(plan.statusCode, 500);
    expect(plan.delay, const Duration(milliseconds: 120));
    expect(plan.body, '{"error": "boom"}');
    expect(plan.scenarioName, 'Server Error');
    expect(header(plan, 'X-Scenario'), 'yes');
    expect(header(plan, 'X-Default'), isNull); // default headers not mixed in
  });

  test('adds Content-Type when the headers do not set one', () {
    final plan = ResponsePlanner.plan(
      const ServerRoute(
        endpointId: 1,
        method: 'GET',
        path: '/x',
        contentType: 'application/json',
      ),
    );
    expect(header(plan, 'Content-Type'), 'application/json');
  });

  test('keeps a Content-Type header the user configured', () {
    final plan = ResponsePlanner.plan(
      const ServerRoute(
        endpointId: 1,
        method: 'GET',
        path: '/x',
        headers: [ServerHeader('content-type', 'text/plain')],
      ),
    );
    expect(plan.headers.where((h) => h.name.toLowerCase() == 'content-type'),
        hasLength(1));
    expect(header(plan, 'Content-Type'), 'text/plain');
  });

  test('drops headers with blank names and trims names', () {
    final plan = ResponsePlanner.plan(
      const ServerRoute(
        endpointId: 1,
        method: 'GET',
        path: '/x',
        headers: [ServerHeader('  ', 'v'), ServerHeader(' X-A ', '1')],
      ),
    );
    expect(header(plan, 'X-A'), '1');
    expect(plan.headers.any((h) => h.name.trim().isEmpty), isFalse);
  });

  test('a negative delay becomes zero', () {
    final plan = ResponsePlanner.plan(
      const ServerRoute(endpointId: 1, method: 'GET', path: '/x', delayMs: -5),
    );
    expect(plan.delay, Duration.zero);
  });

  group('sanitizeHeaderValue', () {
    test('keeps printable ASCII', () {
      expect(sanitizeHeaderValue('Bearer abc.def-123'), 'Bearer abc.def-123');
    });

    test('replaces newlines (header injection) and non-ASCII', () {
      expect(sanitizeHeaderValue('a\r\nSet-Cookie: x'), 'a??Set-Cookie: x');
      expect(sanitizeHeaderValue('café'), 'caf?');
    });

    test('trims surrounding whitespace', () {
      expect(sanitizeHeaderValue('  v  '), 'v');
    });
  });
}
