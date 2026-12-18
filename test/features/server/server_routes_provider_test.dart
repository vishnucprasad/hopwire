import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:hopwire/features/server/presentation/server_routes_provider.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  RouteTable? currentTable() => switch (container.read(currentRouteTableProvider)) {
        AsyncData(:final value) => value,
        _ => null,
      };

  Future<void> waitUntil(bool Function() condition) async {
    final end = DateTime.now().add(const Duration(seconds: 3));
    while (!condition()) {
      if (DateTime.now().isAfter(end)) fail('Timed out waiting for condition');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('builds a table for the current workspace and follows edits', () async {
    // Keep the provider alive and listening.
    final sub = container.listen(currentRouteTableProvider, (_, _) {});
    addTearDown(sub.close);

    final workspace = await container.read(currentWorkspaceProvider.future);
    final endpoints = container.read(endpointRepositoryProvider);

    await waitUntil(() => currentTable() != null);
    expect(currentTable()!.length, 0);

    await endpoints.create(
      workspaceId: workspace.id,
      method: HttpMethod.get,
      path: '/api/products',
    );

    await waitUntil(() => currentTable()?.length == 1);
    expect(
      currentTable()!.lookup('GET', '/api/products'),
      isA<RouteFound>(),
    );
  });

  test('switching workspace switches the served routes', () async {
    final sub = container.listen(currentRouteTableProvider, (_, _) {});
    addTearDown(sub.close);

    final first = await container.read(currentWorkspaceProvider.future);
    final workspaces = container.read(workspaceRepositoryProvider);
    final endpoints = container.read(endpointRepositoryProvider);

    final second = await workspaces.create('Second');
    await endpoints.create(
      workspaceId: first.id,
      method: HttpMethod.get,
      path: '/in-first',
    );
    await endpoints.create(
      workspaceId: second.id,
      method: HttpMethod.get,
      path: '/in-second',
    );

    await waitUntil(
      () => currentTable()?.lookup('GET', '/in-first') is RouteFound,
    );
    expect(currentTable()!.lookup('GET', '/in-second'), isA<RouteNotFound>());

    await container.read(currentWorkspaceProvider.notifier).select(second);

    await waitUntil(
      () => currentTable()?.lookup('GET', '/in-second') is RouteFound,
    );
    expect(currentTable()!.lookup('GET', '/in-first'), isA<RouteNotFound>());
  });
}
