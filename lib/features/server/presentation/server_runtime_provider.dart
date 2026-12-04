import 'package:hopwire/app/config/app_config.dart';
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

/// PLACEHOLDER. Toggling only flips local state so the header can be built
/// and tested. Phase 5 replaces this with a controller that owns the real
/// Dart `HttpServer` lifecycle (start, stop, port conflicts).
@Riverpod(keepAlive: true)
class ServerRuntime extends _$ServerRuntime {
  @override
  ServerStatus build() => ServerStatus.stopped;

  void toggle() {
    state = state == ServerStatus.running
        ? ServerStatus.stopped
        : ServerStatus.running;
  }
}

/// Placeholder: will derive from the host/port stored in settings.
@riverpod
String serverBaseUrl(Ref ref) =>
    'http://${AppConfig.defaultHost}:${AppConfig.defaultPort}';
