import 'package:hopwire/core/database/enums.dart';

/// Pure validation rules. No Flutter imports, so the mock server engine
/// (Phase 5) and the UI share exactly the same checks.
abstract final class EndpointRules {
  static const maxTokenLength = 4096;
  static const maxPathLength = 200;
  static const minStatusCode = 100;
  static const maxStatusCode = 599;
  static const maxDelayMs = 60000;

  /// Returns an error message, or null if [raw] is a usable path.
  /// A missing leading `/` is fine ([normalizePath] adds it).
  static String? validatePath(String raw) {
    final p = raw.trim();
    if (p.isEmpty) return 'Enter a path, for example /api/products.';
    if (RegExp(r'\s').hasMatch(p)) return 'Path cannot contain spaces.';
    if (p.contains('?') || p.contains('#')) {
      return 'Add query parameters in the Request tab, not in the path.';
    }
    if (p.contains('//')) return 'Path cannot contain empty segments.';
    if (p.length > maxPathLength) {
      return 'Use $maxPathLength characters or fewer.';
    }
    return null;
  }

  /// `api/products/` → `/api/products`. The root `/` stays as is.
  /// Call only with a path that passed [validatePath].
  static String normalizePath(String raw) {
    var p = raw.trim();
    if (!p.startsWith('/')) p = '/$p';
    while (p.length > 1 && p.endsWith('/')) {
      p = p.substring(0, p.length - 1);
    }
    return p;
  }

  static String? validateStatusCode(int code) {
    if (code < minStatusCode || code > maxStatusCode) {
      return 'Status code must be between $minStatusCode and $maxStatusCode.';
    }
    return null;
  }

  /// A bearer token travels in a header, so it can't contain whitespace.
  /// An empty token is valid: it means "accept any bearer token".
  static String? validateAuthToken(AuthType type, String token) {
    if (type != AuthType.bearer) return null;
    final t = token.trim();
    if (RegExp(r'\s').hasMatch(t)) return 'Token cannot contain spaces.';
    if (t.length > maxTokenLength) {
      return 'Use $maxTokenLength characters or fewer.';
    }
    return null;
  }

  static String? validateDelay(int ms) {
    if (ms < 0 || ms > maxDelayMs) {
      return 'Delay must be between 0 and $maxDelayMs ms.';
    }
    return null;
  }
}
