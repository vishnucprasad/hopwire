import 'package:hopwire/core/server/server_models.dart';

/// What to send back for a matched route.
class PlannedResponse {
  const PlannedResponse({
    required this.statusCode,
    required this.delay,
    required this.body,
    required this.headers,
    required this.scenarioName,
  });

  final int statusCode;
  final Duration delay;
  final String body;

  /// Always includes a Content-Type.
  final List<ServerHeader> headers;

  /// The active scenario's name, or `Default` for the endpoint's own
  /// response.
  final String scenarioName;
}

/// Header values must be printable ASCII: anything else (newlines, control
/// characters, non-Latin text) would make `dart:io` reject the response or
/// allow header injection.
String sanitizeHeaderValue(String value) {
  final out = StringBuffer();
  for (final unit in value.codeUnits) {
    final printable = unit == 0x09 || (unit >= 0x20 && unit <= 0x7E);
    out.writeCharCode(printable ? unit : 0x3F); // '?'
  }
  return out.toString().trim();
}

abstract final class ResponsePlanner {
  static const defaultScenarioName = 'Default';

  /// The active scenario decides the response; with none active, the
  /// endpoint's own (default) response is used.
  static PlannedResponse plan(ServerRoute route) {
    final active = route.scenarios.where((s) => s.isActive).firstOrNull;

    final int statusCode;
    final int delayMs;
    final String contentType;
    final String body;
    final List<ServerHeader> source;
    final String name;

    if (active != null) {
      statusCode = active.statusCode;
      delayMs = active.delayMs;
      contentType = active.contentType;
      body = active.body;
      source = active.headers;
      name = active.name;
    } else {
      statusCode = route.statusCode;
      delayMs = route.delayMs;
      contentType = route.contentType;
      body = route.body;
      source = route.headers;
      name = defaultScenarioName;
    }

    final headers = <ServerHeader>[
      for (final h in source)
        if (h.name.trim().isNotEmpty)
          ServerHeader(h.name.trim(), sanitizeHeaderValue(h.value)),
    ];
    if (!headers.any((h) => h.name.toLowerCase() == 'content-type')) {
      headers.add(ServerHeader('Content-Type', contentType));
    }

    return PlannedResponse(
      statusCode: statusCode,
      delay: Duration(milliseconds: delayMs < 0 ? 0 : delayMs),
      body: body,
      headers: headers,
      scenarioName: name,
    );
  }
}
