import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';

ServerRoute route(String method, String path, [int id = 1]) =>
    ServerRoute(endpointId: id, method: method, path: path);

ServerRoute? found(RouteLookup l) => l is RouteFound ? l.route : null;

void main() {
  final table = RouteTable([
    route('GET', '/api/products', 1),
    route('POST', '/api/products', 2),
    route('GET', '/api/orders', 3),
    route('GET', '/', 4),
    route('GET', '/api/hello world', 5),
  ]);

  test('finds an exact method + path', () {
    expect(found(table.lookup('GET', '/api/orders'))!.endpointId, 3);
  });

  test('distinguishes methods on the same path', () {
    expect(found(table.lookup('GET', '/api/products'))!.endpointId, 1);
    expect(found(table.lookup('POST', '/api/products'))!.endpointId, 2);
  });

  test('method matching ignores case', () {
    expect(found(table.lookup('get', '/api/orders'))!.endpointId, 3);
  });

  test('ignores trailing slashes on the request', () {
    expect(found(table.lookup('GET', '/api/orders/'))!.endpointId, 3);
    expect(found(table.lookup('GET', '/api/orders///'))!.endpointId, 3);
  });

  test('ignores trailing slashes on the route', () {
    final t = RouteTable([route('GET', '/api/x/')]);
    expect(t.lookup('GET', '/api/x'), isA<RouteFound>());
  });

  test('the root path works', () {
    expect(found(table.lookup('GET', '/'))!.endpointId, 4);
    expect(found(table.lookup('GET', ''))!.endpointId, 4);
  });

  test('decodes percent-encoding', () {
    expect(found(table.lookup('GET', '/api/hello%20world'))!.endpointId, 5);
  });

  test('malformed percent-encodings do not throw', () {
    expect(table.lookup('GET', '/api/%E0%A4%A'), isA<RouteNotFound>()); // truncated
    expect(table.lookup('GET', '/api/%'), isA<RouteNotFound>());
    expect(table.lookup('GET', '/api/%FF%FE'), isA<RouteNotFound>()); // bad UTF-8
  });

  test('paths are case-sensitive', () {
    expect(table.lookup('GET', '/API/orders'), isA<RouteNotFound>());
  });

  test('unknown path is not found', () {
    expect(table.lookup('GET', '/nope'), isA<RouteNotFound>());
  });

  test('known path with another method is 405 with sorted allowed methods',
      () {
    final result = table.lookup('DELETE', '/api/products');
    expect(result, isA<MethodNotAllowed>());
    expect((result as MethodNotAllowed).allowed, ['GET', 'POST']);
  });

  test('path parameters are matched literally for now', () {
    final t = RouteTable([route('GET', '/api/users/:id')]);
    expect(t.lookup('GET', '/api/users/:id'), isA<RouteFound>());
    expect(t.lookup('GET', '/api/users/42'), isA<RouteNotFound>());
  });

  test('length counts routes', () {
    expect(table.length, 5);
    expect(RouteTable(const []).length, 0);
  });
}
