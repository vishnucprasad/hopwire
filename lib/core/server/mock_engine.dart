import 'dart:convert';

import 'package:hopwire/core/server/request_validator.dart';
import 'package:hopwire/core/server/response_planner.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';

/// How a request ended. Recorded in request history (Phase 7).
enum RequestOutcome {
  /// Matched an endpoint and served its (scenario) response.
  served,
  notFound,
  methodNotAllowed,
  unauthorized,
  invalidRequest,

  /// A browser's CORS preflight (OPTIONS) that the server answered
  /// automatically. History can hide these.
  preflight,

  /// Request body larger than the server accepts → 413.
  payloadTooLarge,

  /// Something unexpected failed inside the server → 500.
  internalError,
}

/// Everything the HTTP layer needs to answer a request.
class EngineResponse {
  const EngineResponse({
    required this.outcome,
    required this.statusCode,
    required this.headers,
    required this.body,
    this.delay = Duration.zero,
    this.endpointId,
    this.scenarioName,
  });

  final RequestOutcome outcome;
  final int statusCode;
  final List<ServerHeader> headers;
  final String body;

  /// Simulated latency to wait before sending. Only for served responses.
  final Duration delay;

  /// The matched endpoint, if any (also set when validation rejected it).
  final int? endpointId;

  /// `Default` or the active scenario's name, for served responses.
  final String? scenarioName;
}

/// The mock server's brain: request in, response out, no I/O.
///
/// Lifecycle (matches the project's request flow):
/// match route → validate request → pick active scenario → build response.
/// The HTTP layer applies [EngineResponse.delay], writes the response and
/// records history.
class MockEngine {
  const MockEngine();

  static const _json = 'application/json';

  EngineResponse handle(ServerRequest request, RouteTable table) {
    switch (table.lookup(request.method, request.path)) {
      case RouteNotFound():
        return _error(
          RequestOutcome.notFound,
          404,
          'not_found',
          'No enabled endpoint matches ${request.method} ${request.path}.',
        );

      case MethodNotAllowed(:final allowed):
        return _error(
          RequestOutcome.methodNotAllowed,
          405,
          'method_not_allowed',
          '${request.path} is not defined for ${request.method}. '
              'Defined for: ${allowed.join(', ')}.',
          extraHeaders: [ServerHeader('Allow', allowed.join(', '))],
        );

      case RouteFound(:final route):
        final validation = RequestValidator.validate(route, request);
        if (!validation.isValid) return _rejected(route, validation);

        final plan = ResponsePlanner.plan(route);
        return EngineResponse(
          outcome: RequestOutcome.served,
          statusCode: plan.statusCode,
          headers: [
            ...plan.headers,
            ServerHeader(
              'X-Hopwire-Scenario',
              sanitizeHeaderValue(plan.scenarioName),
            ),
          ],
          body: plan.body,
          delay: plan.delay,
          endpointId: route.endpointId,
          scenarioName: plan.scenarioName,
        );
    }
  }

  EngineResponse _rejected(ServerRoute route, ValidationResult validation) {
    if (validation.isUnauthorized) {
      return _error(
        RequestOutcome.unauthorized,
        401,
        'unauthorized',
        validation.failures.first.message,
        extraHeaders: const [ServerHeader('WWW-Authenticate', 'Bearer')],
        endpointId: route.endpointId,
      );
    }
    return _error(
      RequestOutcome.invalidRequest,
      400,
      'invalid_request',
      'The request does not match this endpoint\'s configuration.',
      details: [for (final f in validation.failures) f.message],
      endpointId: route.endpointId,
    );
  }

  EngineResponse _error(
    RequestOutcome outcome,
    int status,
    String code,
    String message, {
    List<String> details = const [],
    List<ServerHeader> extraHeaders = const [],
    int? endpointId,
  }) {
    final body = const JsonEncoder.withIndent('  ').convert({
      'error': code,
      'message': message,
      if (details.isNotEmpty) 'details': details,
    });
    return EngineResponse(
      outcome: outcome,
      statusCode: status,
      headers: [
        const ServerHeader('Content-Type', _json),
        ServerHeader('X-Hopwire-Error', code),
        ...extraHeaders,
      ],
      body: body,
      endpointId: endpointId,
    );
  }
}
