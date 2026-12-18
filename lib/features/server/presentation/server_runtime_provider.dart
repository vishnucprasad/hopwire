import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/core/database/setting_keys.dart';
import 'package:hopwire/core/database/settings_store.dart';
import 'package:hopwire/core/server/mock_server.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/features/server/domain/server_settings.dart';
import 'package:hopwire/features/server/presentation/server_routes_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'server_runtime_provider.g.dart';

enum ServerStatus {
  stopped('Stopped'),
  starting('Starting'),
  running('Running'),
  error('Error');

  const ServerStatus(this.label);
  final String label;
}

/// What the UI shows about the server.
@immutable
class ServerState {
  const ServerState({
    this.status = ServerStatus.stopped,
    this.boundHost,
    this.boundPort,
    this.error,
  });

  final ServerStatus status;

  /// The address the server really listens on (set while running).
  final String? boundHost;
  final int? boundPort;

  /// Why the last start failed (set while in the error state).
  final String? error;

  bool get isRunning => status == ServerStatus.running;
}

/// The one mock server of the app. Disposed with the container, so quitting
/// always frees the port.
@Riverpod(keepAlive: true)
MockServer mockServer(Ref ref) {
  final server = MockServer();
  ref.onDispose(server.dispose);
  return server;
}

/// Host and port from settings, falling back to the defaults.
@Riverpod(keepAlive: true)
Future<ServerSettings> serverSettings(Ref ref) async {
  final store = ref.watch(settingsStoreProvider);
  return ServerSettings.parse(
    host: await store.get(SettingKeys.serverHost),
    port: await store.get(SettingKeys.serverPort),
  );
}

/// Starts and stops the mock server and keeps it in sync with the data.
///
/// While running, every edit to endpoints or scenarios, and every switch of
/// workspace, is applied to the server's route table immediately. Changing
/// host or port in settings takes effect on the next start.
@Riverpod(keepAlive: true)
class ServerRuntime extends _$ServerRuntime {
  ProviderSubscription<AsyncValue<RouteTable>>? _routeSync;

  @override
  ServerState build() {
    ref.onDispose(() => _routeSync?.close());
    return const ServerState();
  }

  MockServer get _server => ref.read(mockServerProvider);

  Future<void> start() async {
    if (state.status == ServerStatus.starting || state.isRunning) return;
    state = const ServerState(status: ServerStatus.starting);

    // Subscribe BEFORE waiting for the first table. Nothing else in the UI
    // watches the route table, and a stream-backed provider that nobody
    // listens to may never deliver its first value; waiting on a bare
    // `read(...future)` could leave the server stuck in "Starting".
    // The same subscription then keeps the running server up to date.
    final sync = ref.listen(currentRouteTableProvider, (_, next) {
      if (next case AsyncData(:final value)) _server.routes = value;
    });

    try {
      final settings = await ref.read(serverSettingsProvider.future);
      // Load the routes first, so the very first request is already served
      // correctly instead of getting a 404.
      final table = await ref.read(currentRouteTableProvider.future);
      if (!ref.mounted) {
        sync.close();
        return;
      }

      _server.routes = table;
      await _server.start(host: settings.host, port: settings.port);
      if (!ref.mounted) {
        sync.close();
        await _server.stop();
        return;
      }

      _routeSync = sync;
      // An edit may have landed while the server was starting.
      if (ref.read(currentRouteTableProvider) case AsyncData(:final value)) {
        _server.routes = value;
      }

      state = ServerState(
        status: ServerStatus.running,
        boundHost: _server.host,
        boundPort: _server.port,
      );
    } on MockServerException catch (e) {
      sync.close();
      if (ref.mounted) {
        state = ServerState(status: ServerStatus.error, error: e.message);
      }
    } catch (e) {
      sync.close();
      if (ref.mounted) {
        state = ServerState(
          status: ServerStatus.error,
          error: 'Could not start the server: $e',
        );
      }
    }
  }

  Future<void> stop() async {
    if (!state.isRunning) {
      // Stopping from the error state just clears the error.
      if (state.status == ServerStatus.error) state = const ServerState();
      return;
    }
    _routeSync?.close();
    _routeSync = null;
    await _server.stop();
    if (ref.mounted) state = const ServerState();
  }

  Future<void> toggle() => state.isRunning ? stop() : start();

  /// Hides a start-up error without retrying.
  void dismissError() {
    if (state.status == ServerStatus.error) state = const ServerState();
  }
}

/// The address shown in the header and the editors: the real bound address
/// while running, otherwise the configured one.
@riverpod
String serverBaseUrl(Ref ref) {
  final server = ref.watch(serverRuntimeProvider);
  if (server.isRunning &&
      server.boundHost != null &&
      server.boundPort != null) {
    return 'http://${server.boundHost}:${server.boundPort}';
  }
  final settings = switch (ref.watch(serverSettingsProvider)) {
    AsyncData(:final value) => value,
    _ => ServerSettings.defaults,
  };
  return settings.baseUrl;
}
