/// Compares the *shape* of a JSON value with an example, ignoring the
/// example's actual values: `{"email": "a@b.c"}` accepts any string email.
///
/// Rules:
/// - An example `null` accepts anything (the type is unknown).
/// - Types must match: object, array, string, number, boolean, null.
/// - Every key of an example object must exist in the actual object, with a
///   matching shape. Extra keys in the actual object are fine.
/// - For an example array, every actual element must match the example's
///   first element. An empty example array accepts any array.
abstract final class JsonShape {
  /// Human-readable problems, e.g. `$.email: expected string, got number`.
  /// Empty means the actual value matches the example.
  static List<String> mismatches(
    Object? expected,
    Object? actual, {
    String path = r'$',
  }) {
    if (expected == null) return const [];

    final expectedType = typeOf(expected);
    final actualType = typeOf(actual);
    if (expectedType != actualType) {
      return ['$path: expected $expectedType, got $actualType'];
    }

    if (expected is Map && actual is Map) {
      final problems = <String>[];
      for (final key in expected.keys) {
        if (!actual.containsKey(key)) {
          problems.add('$path.$key: missing');
        } else {
          problems.addAll(
            mismatches(expected[key], actual[key], path: '$path.$key'),
          );
        }
      }
      return problems;
    }

    if (expected is List && actual is List) {
      if (expected.isEmpty) return const [];
      final problems = <String>[];
      for (var i = 0; i < actual.length; i++) {
        problems.addAll(
          mismatches(expected.first, actual[i], path: '$path[$i]'),
        );
      }
      return problems;
    }

    return const [];
  }

  static String typeOf(Object? value) {
    if (value == null) return 'null';
    if (value is bool) return 'boolean';
    if (value is num) return 'number';
    if (value is String) return 'string';
    if (value is List) return 'array';
    return 'object';
  }
}
