import 'package:hopwire/core/server/mock_engine.dart';

/// One request/response pair as seen by the server. Emitted on
/// `MockServer.requests` after the response is sent. Phase 7 persists these
/// into request history.
class RequestLogEntry {
  const RequestLogEntry({
    required this.timestamp,
    required this.method,
    required this.path,
    required this.queryString,
    required this.requestHeaders,
    required this.requestBody,
    required this.statusCode,
    required this.responseHeaders,
    required this.responseBody,
    required this.responseSizeBytes,
    required this.duration,
    required this.outcome,
    this.endpointId,
    this.scenarioName,
  });

  /// When the request arrived.
  final DateTime timestamp;
  final String method;
  final String path;

  /// Raw query string without the `?`.
  final String queryString;

  /// Names are lowercased; repeated headers are joined with `, `.
  final Map<String, String> requestHeaders;
  final String requestBody;

  final int statusCode;
  final Map<String, String> responseHeaders;
  final String responseBody;
  final int responseSizeBytes;

  /// Arrival to end of response, so it includes the simulated delay.
  final Duration duration;

  final RequestOutcome outcome;
  final int? endpointId;
  final String? scenarioName;

  @override
  String toString() =>
      '$method $path → $statusCode (${duration.inMilliseconds} ms, ${outcome.name})';
}
