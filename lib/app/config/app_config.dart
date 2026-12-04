/// App-wide constants. Server host/port here are only the *defaults*;
/// user-configured values will come from settings (persisted in SQLite).
abstract final class AppConfig {
  static const appName = 'Hopwire';
  static const tagline = 'Mock it. Run it. Ship it.';
  static const version = '1.0';

  static const defaultHost = '127.0.0.1';
  static const defaultPort = 8080;

  /// Placeholder until workspaces exist (Phase 2).
  static const defaultWorkspaceName = 'Default workspace';
}
