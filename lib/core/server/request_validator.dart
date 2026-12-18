import 'dart:convert';

import 'package:hopwire/core/server/json_shape.dart';
import 'package:hopwire/core/server/server_models.dart';

enum FailureKind {
  /// Missing or wrong bearer token → 401.
  unauthorized,

  /// Missing header or body that doesn't match → 400.
  invalid,
}

class ValidationFailure {
  const ValidationFailure(this.kind, this.message);

  final FailureKind kind;
  final String message;
}

class ValidationResult {
  const ValidationResult(this.failures);

  static const ok = ValidationResult([]);

  final List<ValidationFailure> failures;

  bool get isValid => failures.isEmpty;

  bool get isUnauthorized =>
      failures.any((f) => f.kind == FailureKind.unauthorized);

  /// 401 for authentication failures, 400 for everything else.
  int get statusCode => isValid ? 200 : (isUnauthorized ? 401 : 400);
}

/// Checks an incoming request against a route's configured expectations:
///
/// 1. Bearer authentication (401). Checked first, and on its own: a
///    client that isn't authenticated learns nothing else about the route.
/// 2. Required headers (400): each enabled header must be present, and
///    must have the configured value if one is set.
/// 3. Expected JSON body (400): the body must be JSON with the same shape
///    as the configured example (see [JsonShape]).
///
/// Query parameters are documentation only for now, not enforced.
abstract final class RequestValidator {
  static const maxReportedMismatches = 10;

  static final _bearer =
      RegExp(r'^\s*Bearer\s+(\S+)\s*$', caseSensitive: false);

  static ValidationResult validate(ServerRoute route, ServerRequest request) {
    if (route.requiresBearer) {
      final auth = _checkBearer(route, request);
      if (auth != null) return ValidationResult([auth]);
    }

    final failures = <ValidationFailure>[
      ..._checkHeaders(route, request),
      ..._checkBody(route, request),
    ];
    return failures.isEmpty ? ValidationResult.ok : ValidationResult(failures);
  }

  /// The token from `Authorization: Bearer <token>`, or null.
  static String? bearerTokenOf(Map<String, String> lowercasedHeaders) {
    final value = lowercasedHeaders['authorization'];
    if (value == null) return null;
    return _bearer.firstMatch(value)?.group(1);
  }

  static ValidationFailure? _checkBearer(
    ServerRoute route,
    ServerRequest request,
  ) {
    final token = bearerTokenOf(request.headers);
    if (token == null) {
      return const ValidationFailure(
        FailureKind.unauthorized,
        'Missing bearer token. Send "Authorization: Bearer <token>".',
      );
    }
    // An empty configured token means any bearer token is accepted.
    if (route.bearerToken.isNotEmpty && token != route.bearerToken) {
      return const ValidationFailure(
        FailureKind.unauthorized,
        'Invalid bearer token.',
      );
    }
    return null;
  }

  static List<ValidationFailure> _checkHeaders(
    ServerRoute route,
    ServerRequest request,
  ) {
    final failures = <ValidationFailure>[];
    for (final required in route.requiredHeaders) {
      final name = required.name.trim().toLowerCase();
      if (name.isEmpty) continue;
      // The Authentication setting wins over a manual Authorization row.
      if (route.requiresBearer && name == 'authorization') continue;

      final actual = request.headers[name];
      if (actual == null) {
        failures.add(
          ValidationFailure(
            FailureKind.invalid,
            'Missing required header "${required.name.trim()}".',
          ),
        );
      } else if (required.value.trim().isNotEmpty &&
          actual.trim() != required.value.trim()) {
        failures.add(
          ValidationFailure(
            FailureKind.invalid,
            'Header "${required.name.trim()}" must be '
            '"${required.value.trim()}".',
          ),
        );
      }
    }
    return failures;
  }

  static List<ValidationFailure> _checkBody(
    ServerRoute route,
    ServerRequest request,
  ) {
    if (route.expectedBody.trim().isEmpty) return const [];

    Object? expected;
    try {
      expected = jsonDecode(route.expectedBody);
    } on FormatException {
      // The configured example isn't valid JSON, so there is nothing
      // reliable to compare against. Don't reject requests for that.
      return const [];
    }

    if (request.body.trim().isEmpty) {
      return const [
        ValidationFailure(
          FailureKind.invalid,
          'Request body is required and must be JSON.',
        ),
      ];
    }

    Object? actual;
    try {
      actual = jsonDecode(request.body);
    } on FormatException {
      return const [
        ValidationFailure(FailureKind.invalid, 'Request body is not valid JSON.'),
      ];
    }

    return [
      for (final problem in JsonShape.mismatches(expected, actual)
          .take(maxReportedMismatches))
        ValidationFailure(FailureKind.invalid, 'Body $problem'),
    ];
  }
}
