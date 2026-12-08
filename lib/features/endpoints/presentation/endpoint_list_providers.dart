import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_list_logic.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'endpoint_list_providers.g.dart';

/// Text in the "Filter routes..." box.
@Riverpod(keepAlive: true)
class EndpointSearch extends _$EndpointSearch {
  @override
  String build() => '';

  void set(String query) => state = query;
}

/// The endpoint the user clicked. May be stale (deleted, other workspace);
/// read [effectiveSelectedEndpointId] for the one to actually show.
@Riverpod(keepAlive: true)
class SelectedEndpoint extends _$SelectedEndpoint {
  @override
  int? build() => null;

  void select(int? id) => state = id;
}

/// The selected endpoint id after falling back to the first endpoint when
/// the user's choice no longer exists.
@riverpod
int? effectiveSelectedEndpointId(Ref ref) {
  final list = switch (ref.watch(endpointSummariesProvider)) {
    AsyncData(:final value) => value,
    _ => const <EndpointSummary>[],
  };
  return resolveSelectedId(list, ref.watch(selectedEndpointProvider));
}
