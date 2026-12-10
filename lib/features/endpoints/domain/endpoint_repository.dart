import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';

/// All methods throw [EndpointException] for rule violations the user can
/// fix (see EndpointRules, plus duplicate routes).
abstract interface class EndpointRepository {
  /// Endpoints of one workspace, ordered by path then method.
  Stream<List<EndpointSummary>> watchSummaries(int workspaceId);

  /// Null if the endpoint no longer exists.
  Future<Endpoint?> getById(int id);

  /// Creates an endpoint with the default response (200, `{}`, JSON).
  /// The path is normalized (`api/x/` → `/api/x`).
  Future<Endpoint> create({
    required int workspaceId,
    required HttpMethod method,
    required String path,
    String name = '',
  });

  /// Saves every editable field and replaces the key-value lists, in one
  /// transaction. Key-value rows with a blank name are dropped.
  Future<Endpoint> save(Endpoint endpoint);

  /// Copies the endpoint, its key-values and its scenarios to a free path
  /// such as `/api/products-copy`.
  Future<Endpoint> duplicate(int id);

  Future<void> setEnabled(int id, bool enabled);

  /// Also deletes its key-values and scenarios.
  Future<void> delete(int id);
}
