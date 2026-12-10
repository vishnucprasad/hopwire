import 'package:hopwire/features/endpoints/domain/endpoint.dart'
    show KeyValueItem;
import 'package:hopwire/features/scenarios/domain/scenario.dart';

/// All methods throw [ScenarioException] for rule violations the user can
/// fix (empty or duplicate name, invalid status code or delay...).
abstract interface class ScenarioRepository {
  /// Scenarios of one endpoint in creation order. Emits on every change.
  Stream<List<ScenarioSummary>> watchSummaries(int endpointId);

  /// Null if the scenario no longer exists.
  Future<Scenario?> getById(int id);

  /// Creates an inactive scenario. Any value left null is copied from the
  /// endpoint's saved default response (status, delay, content type, body
  /// and response headers). Names are unique per endpoint, ignoring case.
  Future<Scenario> create({
    required int endpointId,
    required String name,
    String description = '',
    int? statusCode,
    int? delayMs,
    String? contentType,
    String? responseBody,
    List<KeyValueItem>? headers,
  });

  /// Saves every editable field and replaces the headers, in one
  /// transaction. Does not change which scenario is active.
  Future<Scenario> save(Scenario scenario);

  /// Inactive copy named `<name> (copy)`.
  Future<Scenario> duplicate(int id);

  /// Makes [id] the one active scenario of its endpoint.
  Future<void> setActive(int id);

  /// No scenario active: the endpoint's default response is served.
  Future<void> clearActive(int endpointId);

  Future<void> delete(int id);
}
