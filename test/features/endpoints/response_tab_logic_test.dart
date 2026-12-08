import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/key_value_items_editor.dart';

Endpoint endpoint() {
  final now = DateTime(2026, 1, 1);
  return Endpoint(
    id: 1,
    workspaceId: 1,
    method: HttpMethod.get,
    path: '/api/products',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('key-value conversion', () {
    const items = [
      KeyValueItem(name: 'Content-Type', value: 'application/json'),
      KeyValueItem(
        name: 'X-Debug',
        value: '1',
        description: 'temp',
        enabled: false,
      ),
    ];

    test('round-trips without losing data', () {
      expect(itemsFromRows(rowsFromItems(items)), items);
    });

    test('gives every row its own id', () {
      final rows = rowsFromItems(items);
      expect(rows.map((r) => r.id).toSet(), hasLength(2));
    });

    test('empty list stays empty', () {
      expect(rowsFromItems(const []), isEmpty);
      expect(itemsFromRows(const []), isEmpty);
    });
  });

  group('EndpointEditorState.validationError', () {
    EndpointEditorState stateWith(Endpoint Function(Endpoint) edit) {
      final e = endpoint();
      return EndpointEditorState(saved: e, draft: edit(e));
    }

    test('is null for a valid draft', () {
      expect(stateWith((d) => d).validationError, isNull);
    });

    test('flags a bad path', () {
      expect(
        stateWith((d) => d.copyWith(path: '/a b')).validationError,
        contains('spaces'),
      );
    });

    test('flags an out-of-range status code', () {
      expect(
        stateWith((d) => d.copyWith(statusCode: 99)).validationError,
        contains('Status'),
      );
    });

    test('flags an out-of-range delay', () {
      expect(
        stateWith((d) => d.copyWith(delayMs: 70000)).validationError,
        contains('Delay'),
      );
    });

    test('flags an empty content type', () {
      expect(
        stateWith((d) => d.copyWith(contentType: ' ')).validationError,
        contains('content type'),
      );
    });
  });
}
