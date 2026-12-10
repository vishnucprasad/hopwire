/// Pure rules for scenarios. No Flutter or database imports.
abstract final class ScenarioRules {
  static const maxNameLength = 80;

  static String? validateName(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return 'Enter a scenario name.';
    if (name.length > maxNameLength) {
      return 'Use $maxNameLength characters or fewer.';
    }
    return null;
  }

  /// [base] if no existing name equals it (ignoring case), otherwise
  /// `base 2`, `base 3`, ...
  static String uniqueName(Iterable<String> existing, String base) {
    final taken = existing.map((e) => e.toLowerCase()).toSet();
    if (!taken.contains(base.toLowerCase())) return base;
    var n = 2;
    while (taken.contains('$base $n'.toLowerCase())) {
      n++;
    }
    return '$base $n';
  }
}

/// Starting points offered by "Add scenario". Fields left null are copied
/// from the endpoint's default response when the scenario is created.
class ScenarioPreset {
  const ScenarioPreset({
    required this.label,
    required this.description,
    this.statusCode,
    this.delayMs,
    this.responseBody,
  });

  final String label;
  final String description;
  final int? statusCode;
  final int? delayMs;
  final String? responseBody;

  static const success = ScenarioPreset(
    label: 'Success',
    description: 'The default response.',
  );

  static const emptyResponse = ScenarioPreset(
    label: 'Empty Response',
    description: 'Succeeds but returns no data.',
    statusCode: 200,
    delayMs: 10,
    responseBody: '[]',
  );

  static const unauthorized = ScenarioPreset(
    label: 'Unauthorized',
    description: 'Returns an authentication error.',
    statusCode: 401,
    delayMs: 5,
    responseBody: '{\n'
        '  "error": "unauthorized",\n'
        '  "message": "Missing or invalid authentication token."\n'
        '}',
  );

  static const serverError = ScenarioPreset(
    label: 'Server Error',
    description: 'Returns an internal server error.',
    statusCode: 500,
    delayMs: 120,
    responseBody: '{\n'
        '  "error": "internal_server_error",\n'
        '  "message": "Something went wrong on our end."\n'
        '}',
  );

  static const custom = ScenarioPreset(
    label: 'Custom',
    description: 'A copy of the default response to change.',
  );

  static const all = [success, emptyResponse, unauthorized, serverError, custom];
}
