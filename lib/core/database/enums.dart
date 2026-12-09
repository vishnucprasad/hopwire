/// HTTP methods an endpoint can be defined for.
/// Stored in SQLite by name (`get`, `post`, ...).
enum HttpMethod {
  get,
  post,
  put,
  patch,
  delete;

  /// Uppercase wire format: `GET`, `POST`...
  String get label => name.toUpperCase();

  static HttpMethod? tryParse(String value) {
    final lower = value.toLowerCase();
    for (final m in HttpMethod.values) {
      if (m.name == lower) return m;
    }
    return null;
  }
}

/// Which of an endpoint's key-value lists a row belongs to. One table holds
/// all three, matching the shared KeyValueTable component.
enum KeyValueKind {
  /// Expected query parameters on incoming requests.
  query,

  /// Headers expected on incoming requests.
  requestHeader,

  /// Headers sent back in the mock response.
  responseHeader,
}

/// How a request must authenticate against an endpoint.
enum AuthType {
  none('None'),

  /// `Authorization: Bearer <token>`
  bearer('Bearer Token');

  const AuthType(this.label);
  final String label;
}

/// Where a history entry came from.
enum RequestSource {
  /// Received by the local mock server.
  server,

  /// Sent from the in-app Request Runner.
  runner,
}
