import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/server/route_table.dart';
import 'package:hopwire/features/server/data/drift_route_source.dart';
import 'package:hopwire/features/server/domain/route_source.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'server_routes_provider.g.dart';

@Riverpod(keepAlive: true)
RouteSource routeSource(Ref ref) {
  return DriftRouteSource(ref.watch(appDatabaseProvider));
}

/// The routes of the current workspace as an engine-ready table. Emits a
/// new table after every relevant edit, and switches by itself when the
/// user switches workspace.
@Riverpod(keepAlive: true)
Stream<RouteTable> currentRouteTable(Ref ref) async* {
  final workspace = await ref.watch(currentWorkspaceProvider.future);
  // The workspace can change (or this provider be disposed) while waiting.
  if (!ref.mounted) return;
  yield* ref
      .watch(routeSourceProvider)
      .watchRoutes(workspace.id)
      .map(RouteTable.new);
}
