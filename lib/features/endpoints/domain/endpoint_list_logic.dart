import 'package:hopwire/features/endpoints/domain/endpoint.dart';

/// Filters by method, path or name (case-insensitive), so typing `post` or
/// `/orders` or `catalog` all work. An empty query returns everything.
List<EndpointSummary> filterEndpoints(
  List<EndpointSummary> all,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all
      .where(
        (e) =>
            e.method.label.toLowerCase().contains(q) ||
            e.path.toLowerCase().contains(q) ||
            e.name.toLowerCase().contains(q),
      )
      .toList();
}

/// The endpoint that should be shown as selected: the user's choice if it
/// still exists, otherwise the first endpoint, or null for an empty list.
int? resolveSelectedId(List<EndpointSummary> all, int? selected) {
  if (all.isEmpty) return null;
  if (selected != null && all.any((e) => e.id == selected)) return selected;
  return all.first.id;
}
