import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:hopwire/features/server/domain/server_settings.dart';
import 'package:hopwire/features/server/presentation/server_runtime_provider.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

void main() {
  late AppDatabase db;

  setUpAll(() => HttpOverrides.global = null);
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// A container whose server binds to [port] (0 = any free port).
  ProviderContainer makeContainer({int port = 0}) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        serverSettingsProvider.overrideWith(
          (ref) async => ServerSettings(host: '127.0.0.1', port: port),
        ),
      ],
    );
    addTearDown(container.dispose);
    // The app always has listeners on these: the sidebar watches the current
    // workspace, and the header and sidebar watch the server state. Riverpod
    // pauses providers that nobody listens to (which also pauses their own
    // listeners), so the tests need the same listeners to behave like the app.
    container.listen(currentWorkspaceProvider, (_, _) {});
    container.listen(serverRuntimeProvider, (_, _) {});
    return container;
  }

  ServerState stateOf(ProviderContainer c) => c.read(serverRuntimeProvider);

  /// Status code of a GET, or null if the connection was refused.
  Future<int?> statusOf(int port, String path) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('http://127.0.0.1:$port$path'));
      final res = await req.close();
      await res.drain<void>();
      return res.statusCode;
    } on SocketException {
      return null;
    } on HttpException {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> pollUntil(
    Future<bool> Function() check, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final end = DateTime.now().add(timeout);
    while (!await check()) {
      if (DateTime.now().isAfter(end)) fail('Timed out waiting for condition');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  Future<void> addEndpoint(
    ProviderContainer c,
    String path, {
    int? workspaceId,
  }) async {
    final ws = workspaceId ?? (await c.read(currentWorkspaceProvider.future)).id;
    await c.read(endpointRepositoryProvider).create(
          workspaceId: ws,
          method: HttpMethod.get,
          path: path,
        );
  }

  test('starts stopped', () {
    final c = makeContainer();
    expect(stateOf(c).status, ServerStatus.stopped);
    expect(stateOf(c).error, isNull);
  });

  test('start → running on a real port, serving the saved endpoints', () async {
    final c = makeContainer();
    await addEndpoint(c, '/api/products');

    await c.read(serverRuntimeProvider.notifier).start();

    final state = stateOf(c);
    expect(state.status, ServerStatus.running);
    expect(state.boundHost, '127.0.0.1');
    expect(state.boundPort, greaterThan(0));
    expect(await statusOf(state.boundPort!, '/api/products'), 200);
    expect(await statusOf(state.boundPort!, '/missing'), 404);
  });

  test('the base URL shows the real bound address while running', () async {
    final c = makeContainer();
    await c.read(serverRuntimeProvider.notifier).start();

    expect(
      c.read(serverBaseUrlProvider),
      'http://127.0.0.1:${stateOf(c).boundPort}',
    );
  });

  test('the base URL shows the configured address while stopped', () async {
    final c = makeContainer(port: 4321);
    await c.read(serverSettingsProvider.future);

    expect(c.read(serverBaseUrlProvider), 'http://127.0.0.1:4321');
  });

  test('edits made while running are served immediately', () async {
    final c = makeContainer();
    await c.read(serverRuntimeProvider.notifier).start();
    final port = stateOf(c).boundPort!;
    expect(await statusOf(port, '/late'), 404);

    await addEndpoint(c, '/late');

    await pollUntil(() async => await statusOf(port, '/late') == 200);
  });

  test('switching workspace while running switches the served routes',
      () async {
    final c = makeContainer();
    final first = await c.read(currentWorkspaceProvider.future);
    final second = await c.read(workspaceRepositoryProvider).create('Second');
    await addEndpoint(c, '/in-first', workspaceId: first.id);
    await addEndpoint(c, '/in-second', workspaceId: second.id);

    await c.read(serverRuntimeProvider.notifier).start();
    final port = stateOf(c).boundPort!;
    expect(await statusOf(port, '/in-first'), 200);
    expect(await statusOf(port, '/in-second'), 404);

    await c.read(currentWorkspaceProvider.notifier).select(second);

    await pollUntil(() async => await statusOf(port, '/in-second') == 200);
    expect(await statusOf(port, '/in-first'), 404);
  });

  test('stop → stopped, and the port stops answering', () async {
    final c = makeContainer();
    final notifier = c.read(serverRuntimeProvider.notifier);
    await notifier.start();
    final port = stateOf(c).boundPort!;

    await notifier.stop();

    expect(stateOf(c).status, ServerStatus.stopped);
    expect(stateOf(c).boundPort, isNull);
    expect(await statusOf(port, '/anything'), isNull);
  });

  test('stop is a no-op when already stopped', () async {
    final c = makeContainer();
    await c.read(serverRuntimeProvider.notifier).stop();
    expect(stateOf(c).status, ServerStatus.stopped);
  });

  test('toggle starts, then stops', () async {
    final c = makeContainer();
    final notifier = c.read(serverRuntimeProvider.notifier);

    await notifier.toggle();
    expect(stateOf(c).status, ServerStatus.running);

    await notifier.toggle();
    expect(stateOf(c).status, ServerStatus.stopped);
  });

  test('can be restarted after a stop', () async {
    final c = makeContainer();
    await addEndpoint(c, '/x');
    final notifier = c.read(serverRuntimeProvider.notifier);

    await notifier.start();
    await notifier.stop();
    await notifier.start();

    expect(stateOf(c).status, ServerStatus.running);
    expect(await statusOf(stateOf(c).boundPort!, '/x'), 200);
  });

  test('starting while running changes nothing', () async {
    final c = makeContainer();
    final notifier = c.read(serverRuntimeProvider.notifier);
    await notifier.start();
    final port = stateOf(c).boundPort;

    await notifier.start();

    expect(stateOf(c).status, ServerStatus.running);
    expect(stateOf(c).boundPort, port);
  });

  group('start failures', () {
    test('a taken port → error state with a clear message, then retry works',
        () async {
      final blocker = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => blocker.close(force: true));
      final c = makeContainer(port: blocker.port);
      final notifier = c.read(serverRuntimeProvider.notifier);

      await notifier.start();

      expect(stateOf(c).status, ServerStatus.error);
      expect(stateOf(c).error, contains('already in use'));
      expect(stateOf(c).error, contains('${blocker.port}'));
      expect(stateOf(c).isRunning, isFalse);

      // Free the port and try again.
      await blocker.close(force: true);
      await notifier.start();

      expect(stateOf(c).status, ServerStatus.running);
      expect(stateOf(c).error, isNull);
    });

    test('dismissError returns to stopped', () async {
      final blocker = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => blocker.close(force: true));
      final c = makeContainer(port: blocker.port);
      final notifier = c.read(serverRuntimeProvider.notifier);
      await notifier.start();
      expect(stateOf(c).status, ServerStatus.error);

      notifier.dismissError();

      expect(stateOf(c).status, ServerStatus.stopped);
      expect(stateOf(c).error, isNull);
    });

    test('stopping from the error state clears it', () async {
      final blocker = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => blocker.close(force: true));
      final c = makeContainer(port: blocker.port);
      final notifier = c.read(serverRuntimeProvider.notifier);
      await notifier.start();

      await notifier.stop();

      expect(stateOf(c).status, ServerStatus.stopped);
    });
  });

  test('disposing the container frees the port', () async {
    // Not via makeContainer: the test disposes this one itself.
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        serverSettingsProvider.overrideWith(
          (ref) async => const ServerSettings(host: '127.0.0.1', port: 0),
        ),
      ],
    );
    container.listen(currentWorkspaceProvider, (_, _) {});
    container.listen(serverRuntimeProvider, (_, _) {});
    await container.read(serverRuntimeProvider.notifier).start();
    final port = container.read(serverRuntimeProvider).boundPort!;
    expect(await statusOf(port, '/x'), 404);

    container.dispose();

    await pollUntil(() async => await statusOf(port, '/x') == null);
  });
}
