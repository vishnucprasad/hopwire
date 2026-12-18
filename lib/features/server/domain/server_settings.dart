import 'package:hopwire/app/config/app_config.dart';

/// Where the mock server listens. Stored in settings; the Settings screen
/// (Phase 7) will edit it, until then the defaults apply.
class ServerSettings {
  const ServerSettings({required this.host, required this.port});

  static const defaults = ServerSettings(
    host: AppConfig.defaultHost,
    port: AppConfig.defaultPort,
  );

  final String host;
  final int port;

  String get baseUrl => 'http://$host:$port';

  /// Builds settings from the raw stored strings. Anything missing or
  /// invalid falls back to the default for that field, so a corrupted
  /// setting can never stop the server from starting.
  static ServerSettings parse({String? host, String? port}) {
    final cleanHost = host?.trim() ?? '';
    final parsedPort = int.tryParse(port?.trim() ?? '');
    return ServerSettings(
      host: cleanHost.isEmpty ? defaults.host : cleanHost,
      port: parsedPort != null && parsedPort >= 1 && parsedPort <= 65535
          ? parsedPort
          : defaults.port,
    );
  }

  /// For the future Settings form: an error message, or null if valid.
  static String? validatePort(String raw) {
    final port = int.tryParse(raw.trim());
    if (port == null) return 'Enter a port number, for example 8080.';
    if (port < 1 || port > 65535) return 'Port must be between 1 and 65535.';
    return null;
  }

  static String? validateHost(String raw) {
    final host = raw.trim();
    if (host.isEmpty) return 'Enter a host, for example 127.0.0.1.';
    if (RegExp(r'\s').hasMatch(host)) return 'Host cannot contain spaces.';
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ServerSettings && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);

  @override
  String toString() => 'ServerSettings($host:$port)';
}
