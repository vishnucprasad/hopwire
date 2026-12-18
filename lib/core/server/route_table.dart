import 'package:hopwire/core/server/server_models.dart';

/// Result of looking up a request in a [RouteTable].
sealed class RouteLookup {
  const RouteLookup();
}

class RouteFound extends RouteLookup {
  const RouteFound(this.route);
  final ServerRoute route;
}

/// The path exists, but not for this method.
class MethodNotAllowed extends RouteLookup {
  const MethodNotAllowed(this.allowed);

  /// Methods defined for the path, sorted.
  final List<String> allowed;
}

class RouteNotFound extends RouteLookup {
  const RouteNotFound();
}

/// Exact-match routing on method + path. (Path parameters such as `/:id`
/// are a planned enhancement; for now `:id` is matched literally.)
class RouteTable {
  RouteTable(Iterable<ServerRoute> routes) {
    for (final route in routes) {
      final path = normalizePath(route.path);
      final method = route.method.toUpperCase();
      _byKey['$method $path'] = route;
      (_methodsByPath[path] ??= <String>{}).add(method);
    }
  }

  final Map<String, ServerRoute> _byKey = {};
  final Map<String, Set<String>> _methodsByPath = {};

  int get length => _byKey.length;

  RouteLookup lookup(String method, String path) {
    final normalized = normalizePath(path);
    final found = _byKey['${method.toUpperCase()} $normalized'];
    if (found != null) return RouteFound(found);

    final methods = _methodsByPath[normalized];
    if (methods != null) {
      return MethodNotAllowed(methods.toList()..sort());
    }
    return const RouteNotFound();
  }

  /// `/api/products/` → `/api/products`; `` → `/`; `%20` → space.
  /// Paths are case-sensitive, like on a real server.
  static String normalizePath(String raw) {
    var p = raw;
    try {
      p = Uri.decodeFull(raw);
    } on FormatException {
      // Invalid UTF-8 in a percent-escape: match the raw text.
    } on ArgumentError {
      // Truncated escape such as "%A": match the raw text.
    }
    if (!p.startsWith('/')) p = '/$p';
    while (p.length > 1 && p.endsWith('/')) {
      p = p.substring(0, p.length - 1);
    }
    return p;
  }
}
