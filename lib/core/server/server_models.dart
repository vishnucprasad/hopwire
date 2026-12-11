/// Plain data the mock server engine works with. No Flutter, Drift or
/// Riverpod imports: the engine must run (and be tested) without the UI.
///
/// These are *effective* values. Disabled endpoints, headers and
/// parameters are filtered out when the table is built, so the engine
/// never has to ask "is this enabled?".
library;

class ServerHeader {
  const ServerHeader(this.name, this.value);

  final String name;
  final String value;
}

/// An alternative response of a route.
class ServerScenario {
  const ServerScenario({
    required this.name,
    required this.statusCode,
    required this.delayMs,
    required this.contentType,
    required this.body,
    this.headers = const [],
    this.isActive = false,
  });

  final String name;
  final int statusCode;
  final int delayMs;
  final String contentType;
  final String body;
  final List<ServerHeader> headers;
  final bool isActive;
}

/// One executable endpoint.
class ServerRoute {
  const ServerRoute({
    required this.endpointId,
    required this.method,
    required this.path,
    this.statusCode = 200,
    this.delayMs = 0,
    this.contentType = 'application/json',
    this.body = '{}',
    this.headers = const [],
    this.requiredHeaders = const [],
    this.expectedBody = '',
    this.requiresBearer = false,
    this.bearerToken = '',
    this.scenarios = const [],
  });

  final int endpointId;

  /// Uppercase: `GET`, `POST`...
  final String method;

  /// Normalized: leading `/`, no trailing `/` (except the root).
  final String path;

  // Default response.
  final int statusCode;
  final int delayMs;
  final String contentType;
  final String body;
  final List<ServerHeader> headers;

  // Request expectations.
  final List<ServerHeader> requiredHeaders;

  /// Example JSON the request body must match in shape. Empty = no check.
  final String expectedBody;

  /// When true, requests need `Authorization: Bearer <token>`. An empty
  /// [bearerToken] accepts any token; otherwise it must match exactly.
  final bool requiresBearer;
  final String bearerToken;

  final List<ServerScenario> scenarios;
}

/// An incoming request, reduced to what the engine needs.
class ServerRequest {
  ServerRequest({
    required String method,
    required this.path,
    this.query = const {},
    Map<String, String> headers = const {},
    this.body = '',
  })  : method = method.toUpperCase(),
        headers = {
          for (final e in headers.entries) e.key.toLowerCase(): e.value,
        };

  final String method;

  /// Path only, without the query string.
  final String path;
  final Map<String, List<String>> query;

  /// Header names are lowercased.
  final Map<String, String> headers;
  final String body;
}
