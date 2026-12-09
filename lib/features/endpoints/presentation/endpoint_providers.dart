import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/features/endpoints/data/drift_endpoint_repository.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_repository.dart';
import 'package:hopwire/features/workspaces/presentation/workspace_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'endpoint_providers.g.dart';

@Riverpod(keepAlive: true)
EndpointRepository endpointRepository(Ref ref) {
  return DriftEndpointRepository(ref.watch(appDatabaseProvider));
}

/// Endpoints of the current workspace, live. Switching workspace switches
/// the list automatically.
@riverpod
Stream<List<EndpointSummary>> endpointSummaries(Ref ref) async* {
  final workspace = await ref.watch(currentWorkspaceProvider.future);
  // The current workspace can change (or this provider be disposed) while we
  // waited; the old build must not touch `ref` any more.
  if (!ref.mounted) return;
  yield* ref.watch(endpointRepositoryProvider).watchSummaries(workspace.id);
}
