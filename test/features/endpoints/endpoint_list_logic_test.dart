import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_list_logic.dart';

EndpointSummary ep(int id, HttpMethod m, String path, [String name = '']) {
  return EndpointSummary(
    id: id,
    workspaceId: 1,
    name: name,
    method: m,
    path: path,
    enabled: true,
    statusCode: 200,
  );
}

void main() {
  final all = [
    ep(1, HttpMethod.get, '/api/products', 'List catalog products'),
    ep(2, HttpMethod.post, '/api/products', 'Create product'),
    ep(3, HttpMethod.get, '/api/orders'),
  ];

  group('filterEndpoints', () {
    test('empty or blank query returns everything', () {
      expect(filterEndpoints(all, ''), all);
      expect(filterEndpoints(all, '   '), all);
    });

    test('matches path', () {
      expect(filterEndpoints(all, 'orders').map((e) => e.id), [3]);
    });

    test('matches method, ignoring case', () {
      expect(filterEndpoints(all, 'POST').map((e) => e.id), [2]);
    });

    test('matches name', () {
      expect(filterEndpoints(all, 'catalog').map((e) => e.id), [1]);
    });

    test('returns an empty list when nothing matches', () {
      expect(filterEndpoints(all, 'zzz'), isEmpty);
    });
  });

  group('resolveSelectedId', () {
    test('keeps the selection if it still exists', () {
      expect(resolveSelectedId(all, 2), 2);
    });

    test('falls back to the first endpoint if the selection is gone', () {
      expect(resolveSelectedId(all, 99), 1);
      expect(resolveSelectedId(all, null), 1);
    });

    test('is null for an empty list', () {
      expect(resolveSelectedId(const [], 1), isNull);
    });
  });
}
