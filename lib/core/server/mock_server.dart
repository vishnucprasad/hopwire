import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hopwire/core/server/mock_engine.dart';
import 'package:hopwire/core/server/request_log_entry.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/core/server/server_models.dart';

/// A problem starting the server, with a message that is safe to show.
class MockServerException implements Exception {
  const MockServerException(this.message);

  final String message;

  @override
  String toString() => 'MockServerException: $message';
}

/// Turns a bind failure into something a person can act on. The numbers
/// are the OS error codes for "address in use", "permission denied" and
/// "address not available" on Linux, macOS and Windows.
String describeBindError(
  SocketException error, {
  required String host,
  required int port,
}) {
  switch (error.osError?.errorCode) {
    case 98 || 48 || 10048:
      return 'Port $port is already in use. Stop the other program or '
          'choose a different port.';
    case 13 || 10013:
      return 'Permission denied for port $port. Ports below 1024 usually '
          'need administrator rights.';
    case 99 || 49 || 10049:
      return 'The address $host is not available on this machine.';
  }
  final text =
      '${error.message} ${error.osError?.message ?? ''}'.toLowerCase();
  // Another server inside this same process reports no OS code, only this
  // Dart-specific text. Some platforms also report just the text.
  if (text.contains('shared flag to bind') ||
      text.contains('address already in use')) {
    return 'Port $port is already in use. Stop the other program or '
        'choose a different port.';
  }
  if (text.contains('failed host lookup')) {
    return 'Could not resolve the host "$host".';
  }
  return 'Could not start the server on $host:$port '
      '(${error.osError?.message ?? error.message}).';
}

/// The local mock server: `dart:io`'s [HttpServer] around the [MockEngine].
///
/// It does the I/O the engine doesn't: reads the request, waits out the
/// simulated delay, writes the response, answers CORS preflights, and
/// reports every request on [requests]. No Flutter imports.
class MockServer {
  MockServer({
    this.engine = const MockEngine(),
    RouteTable? routes,
    this.maxRequestBodyBytes = 10 * 1024 * 1024,
  }) : _routes = routes ?? RouteTable(const []);

  final MockEngine engine;

  /// Larger request bodies get a 413.
  final int maxRequestBodyBytes;

  RouteTable _routes;
  HttpServer? _server;
  final _log = StreamController<RequestLogEntry>.broadcast();

  /// The routes being served. Replace them while running to apply edits
  /// without restarting; requests already in flight keep the old table.
  RouteTable get routes => _routes;
  set routes(RouteTable value) => _routes = value;

  bool get isRunning => _server != null;

  /// The bound port (useful when started with port 0), or null.
  int? get port => _server?.port;
  String? get host => _server?.address.address;

  /// Every request handled, after its response was sent.
  Stream<RequestLogEntry> get requests => _log.stream;

  // ── Lifecycle ──────────────────────────────────────────────────────

  Future<void> start({required String host, required int port}) async {
    if (_server != null) {
      throw const MockServerException('The server is already running.');
    }
    if (port < 0 || port > 65535) {
      throw const MockServerException('Port must be between 1 and 65535.');
    }

    final HttpServer server;
    try {
      server = await HttpServer.bind(host, port);
    } on SocketException catch (e) {
      throw MockServerException(describeBindError(e, host: host, port: port));
    }

    server
      ..serverHeader = 'Hopwire'
      ..autoCompress = false;
    // A mock should be transparent: no extra security headers.
    server.defaultResponseHeaders.clear();

    _server = server;
    server.listen(_handle, onError: (Object _, StackTrace __) {});
  }

  /// Stops immediately, dropping connections that are still waiting out a
  /// simulated delay.
  Future<void> stop() async {
    final server = _server;
    if (server == null) return;
    _server = null;
    await server.close(force: true);
  }

  /// Stops and closes the [requests] stream. The server can't be reused.
  Future<void> dispose() async {
    await stop();
    await _log.close();
  }

  // ── Request handling ───────────────────────────────────────────────

  static const _corsMethods = 'GET, POST, PUT, PATCH, DELETE, OPTIONS';

  /// Headers the user can't override: they would break HTTP framing.
  static const _reserved = {'content-length', 'transfer-encoding', 'connection'};

  Future<void> _handle(HttpRequest request) async {
    final arrived = DateTime.now();
    final watch = Stopwatch()..start();
    EngineResponse? result;
    var requestBody = '';

    try {
      final read = await _readBody(request);
      requestBody = read.text;
      final headers = _requestHeaders(request);
      final serverRequest = ServerRequest(
        method: request.method,
        path: request.uri.path,
        query: _query(request.uri),
        headers: headers,
        body: requestBody,
      );

      if (read.tooLarge) {
        result = _tooLarge();
      } else if (_isPreflight(serverRequest)) {
        result = _preflight(serverRequest);
      } else {
        result = engine.handle(serverRequest, _routes);
      }

      if (result.delay > Duration.zero) {
        await Future<void>.delayed(result.delay);
      }
      await _write(request.response, result);
    } catch (e) {
      result = _internalError(e);
      try {
        await _write(request.response, result);
      } catch (_) {
        // The connection is gone (server stopped, client left).
        try {
          await request.response.close();
        } catch (_) {}
      }
    } finally {
      watch.stop();
      final done = result;
      // A request that was cut off by stop() isn't worth reporting.
      if (done != null && _server != null && !_log.isClosed) {
        _log.add(
          _entry(request, arrived, watch.elapsed, requestBody, done),
        );
      }
    }
  }

  Future<({String text, bool tooLarge})> _readBody(HttpRequest request) async {
    final bytes = BytesBuilder(copy: false);
    var size = 0;
    await for (final chunk in request) {
      size += chunk.length;
      if (size > maxRequestBodyBytes) {
        return (text: '', tooLarge: true);
      }
      bytes.add(chunk);
    }
    return (
      text: const Utf8Decoder(allowMalformed: true).convert(bytes.takeBytes()),
      tooLarge: false,
    );
  }

  Map<String, String> _requestHeaders(HttpRequest request) {
    final out = <String, String>{};
    request.headers.forEach((name, values) => out[name] = values.join(', '));
    return out;
  }

  Map<String, List<String>> _query(Uri uri) {
    try {
      return uri.queryParametersAll;
    } on FormatException {
      return const {};
    } on ArgumentError {
      return const {};
    }
  }

  // ── CORS ───────────────────────────────────────────────────────────

  /// A browser's pre-flight: OPTIONS with Origin and
  /// Access-Control-Request-Method. If the user defined an OPTIONS endpoint
  /// for the path, that endpoint answers instead.
  bool _isPreflight(ServerRequest r) {
    return r.method == 'OPTIONS' &&
        r.headers.containsKey('origin') &&
        r.headers.containsKey('access-control-request-method') &&
        _routes.lookup('OPTIONS', r.path) is! RouteFound;
  }

  EngineResponse _preflight(ServerRequest r) {
    final requested = r.headers['access-control-request-headers'];
    return EngineResponse(
      outcome: RequestOutcome.preflight,
      statusCode: 204,
      body: '',
      headers: [
        const ServerHeader('Access-Control-Allow-Origin', '*'),
        const ServerHeader('Access-Control-Allow-Methods', _corsMethods),
        ServerHeader(
          'Access-Control-Allow-Headers',
          requested == null || requested.trim().isEmpty
              ? 'authorization, content-type'
              : requested,
        ),
        const ServerHeader('Access-Control-Max-Age', '600'),
      ],
    );
  }

  // ── Error responses owned by this layer ────────────────────────────

  String get _limitLabel => maxRequestBodyBytes >= 1024 * 1024
      ? '${maxRequestBodyBytes ~/ (1024 * 1024)} MB'
      : '$maxRequestBodyBytes bytes';

  EngineResponse _tooLarge() => _jsonError(
        RequestOutcome.payloadTooLarge,
        413,
        'payload_too_large',
        'The request body is larger than the $_limitLabel limit.',
      );

  EngineResponse _internalError(Object error) => _jsonError(
        RequestOutcome.internalError,
        500,
        'internal_error',
        'The mock server failed to handle this request: $error',
      );

  EngineResponse _jsonError(
    RequestOutcome outcome,
    int status,
    String code,
    String message,
  ) {
    return EngineResponse(
      outcome: outcome,
      statusCode: status,
      headers: [
        const ServerHeader('Content-Type', 'application/json'),
        ServerHeader('X-Hopwire-Error', code),
      ],
      body: const JsonEncoder.withIndent('  ')
          .convert({'error': code, 'message': message}),
    );
  }

  // ── Writing ────────────────────────────────────────────────────────

  Future<void> _write(HttpResponse response, EngineResponse result) async {
    response.statusCode = result.statusCode;

    final present = <String>{};
    for (final h in result.headers) {
      final lower = h.name.toLowerCase();
      if (_reserved.contains(lower)) continue;
      try {
        response.headers.add(h.name, h.value, preserveHeaderCase: true);
        present.add(lower);
      } on FormatException {
        // Invalid header name or value: skip it rather than fail the
        // whole response.
      } on HttpException {
        // Header can't be set (e.g. already committed): skip.
      }
    }

    // Let browser apps read every response, including errors.
    if (!present.contains('access-control-allow-origin')) {
      response.headers.set('Access-Control-Allow-Origin', '*',
          preserveHeaderCase: true);
    }
    if (!present.contains('access-control-expose-headers')) {
      response.headers.set('Access-Control-Expose-Headers', '*',
          preserveHeaderCase: true);
    }

    final status = result.statusCode;
    final bodyAllowed =
        status != 204 && status != 304 && !(status >= 100 && status < 200);
    if (bodyAllowed) {
      final bytes = utf8.encode(result.body);
      response.headers.contentLength = bytes.length;
      response.add(bytes);
    }
    await response.close();
  }

  RequestLogEntry _entry(
    HttpRequest request,
    DateTime arrived,
    Duration elapsed,
    String requestBody,
    EngineResponse result,
  ) {
    final status = result.statusCode;
    final bodyAllowed =
        status != 204 && status != 304 && !(status >= 100 && status < 200);
    final sentBody = bodyAllowed ? result.body : '';

    final responseHeaders = <String, String>{};
    for (final h in result.headers) {
      final key = h.name.toLowerCase();
      responseHeaders[key] =
          responseHeaders.containsKey(key) ? '${responseHeaders[key]}, ${h.value}' : h.value;
    }

    return RequestLogEntry(
      timestamp: arrived,
      method: request.method,
      path: request.uri.path,
      queryString: request.uri.query,
      requestHeaders: _requestHeaders(request),
      requestBody: requestBody,
      statusCode: status,
      responseHeaders: responseHeaders,
      responseBody: sentBody,
      responseSizeBytes: utf8.encode(sentBody).length,
      duration: elapsed,
      outcome: result.outcome,
      endpointId: result.endpointId,
      scenarioName: result.scenarioName,
    );
  }
}
