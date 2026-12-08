/// HTTP status helpers. Pure Dart, so it is usable by both the UI and the
/// mock server engine.
abstract final class HttpStatus {
  static const _reasons = <int, String>{
    200: 'OK',
    201: 'Created',
    202: 'Accepted',
    204: 'No Content',
    301: 'Moved Permanently',
    302: 'Found',
    304: 'Not Modified',
    400: 'Bad Request',
    401: 'Unauthorized',
    403: 'Forbidden',
    404: 'Not Found',
    405: 'Method Not Allowed',
    409: 'Conflict',
    422: 'Unprocessable Entity',
    429: 'Too Many Requests',
    500: 'Internal Server Error',
    502: 'Bad Gateway',
    503: 'Service Unavailable',
  };

  /// Compact wording used in dense tables ("401 Unauth", "500 Error").
  static const _short = <int, String>{
    401: 'Unauth',
    500: 'Error',
    503: 'Unavailable',
  };

  /// Codes offered in the response status dropdown.
  static const common = <int>[
    200,
    201,
    202,
    204,
    400,
    401,
    403,
    404,
    409,
    422,
    429,
    500,
    502,
    503,
  ];

  static String reason(int code, {bool short = false}) {
    if (short && _short.containsKey(code)) return _short[code]!;
    return _reasons[code] ?? '';
  }

  /// `200 OK`, or just `299` for codes without a known reason.
  static String label(int code, {bool short = false}) {
    final r = reason(code, short: short);
    return r.isEmpty ? '$code' : '$code $r';
  }
}
