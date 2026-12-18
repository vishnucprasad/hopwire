import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/server/json_shape.dart';

List<String> check(String expected, String actual) =>
    JsonShape.mismatches(jsonDecode(expected), jsonDecode(actual));

void main() {
  group('types', () {
    test('same types match, values are ignored', () {
      expect(check('{"email": "a@b.c", "age": 3}',
          '{"email": "other", "age": 99}'), isEmpty);
    });

    test('ints and doubles are both "number"', () {
      expect(check('{"price": 1}', '{"price": 1.5}'), isEmpty);
    });

    test('reports a type mismatch with its path', () {
      expect(
        check('{"age": 3}', '{"age": "three"}'),
        [r'$.age: expected number, got string'],
      );
    });

    test('booleans are not strings', () {
      expect(
        check('{"ok": true}', '{"ok": "true"}'),
        [r'$.ok: expected boolean, got string'],
      );
    });

    test('top-level mismatch', () {
      expect(check('{"a": 1}', '[1]'), [r'$: expected object, got array']);
    });
  });

  group('objects', () {
    test('missing keys are reported', () {
      expect(check('{"a": 1, "b": 2}', '{"a": 1}'), [r'$.b: missing']);
    });

    test('extra keys are allowed', () {
      expect(check('{"a": 1}', '{"a": 1, "extra": true}'), isEmpty);
    });

    test('nested objects report the full path', () {
      expect(
        check('{"user": {"name": "x"}}', '{"user": {"name": 5}}'),
        [r'$.user.name: expected string, got number'],
      );
      expect(
        check('{"user": {"name": "x"}}', '{"user": {}}'),
        [r'$.user.name: missing'],
      );
    });
  });

  group('arrays', () {
    test('every element must match the first example element', () {
      expect(
        check('{"ids": [1]}', '{"ids": [1, 2, "x"]}'),
        [r'$.ids[2]: expected number, got string'],
      );
    });

    test('an empty example array accepts any array', () {
      expect(check('{"tags": []}', '{"tags": [1, "a", null]}'), isEmpty);
    });

    test('an empty actual array is fine', () {
      expect(check('{"ids": [1]}', '{"ids": []}'), isEmpty);
    });

    test('arrays of objects are checked per element', () {
      expect(
        check('[{"id": 1}]', '[{"id": 1}, {"name": "x"}]'),
        [r'$[1].id: missing'],
      );
    });
  });

  group('null example', () {
    test('accepts any value', () {
      expect(check('{"note": null}', '{"note": "hi"}'), isEmpty);
      expect(check('{"note": null}', '{"note": 4}'), isEmpty);
      expect(check('{"note": null}', '{"note": null}'), isEmpty);
    });

    test('but the key must still exist', () {
      expect(check('{"note": null}', '{}'), [r'$.note: missing']);
    });
  });

  test('an actual null where a value is expected is a mismatch', () {
    expect(
      check('{"name": "x"}', '{"name": null}'),
      [r'$.name: expected string, got null'],
    );
  });
}
