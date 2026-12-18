import 'package:hopwire/core/server/server_models.dart';

/// Supplies the routes the mock server should serve.
abstract interface class RouteSource {
  /// The executable routes of one workspace: enabled endpoints only, with
  /// enabled headers, their auth settings and all their scenarios.
  Future<List<ServerRoute>> loadRoutes(int workspaceId);

  /// [loadRoutes] now, and again after every change to endpoints,
  /// key-values or scenarios, so edits apply to a running server.
  Stream<List<ServerRoute>> watchRoutes(int workspaceId);
}
