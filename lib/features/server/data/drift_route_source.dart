import 'dart:async';

import 'package:drift/drift.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/core/server/server_models.dart';
import 'package:hopwire/features/server/domain/route_source.dart';

class DriftRouteSource implements RouteSource {
  DriftRouteSource(this._db);

  final AppDatabase _db;

  static const _debounce = Duration(milliseconds: 30);

  /// Reloads the routes whenever endpoints, headers or scenarios change.
  ///
  /// Two deliberate choices:
  /// - It listens to Drift's regular `.watch()` queries, the same mechanism
  ///   the endpoint list uses next to transactions, instead of the raw
  ///   `tableUpdates` stream.
  /// - It is a [StreamController], not an `async*` generator: a generator
  ///   parked in `await for` can't be cancelled until its next `yield`, so
  ///   `cancel()` would hang until the next database change.
  ///
  /// Changes are debounced: one save touches several tables, and waiting a
  /// moment lets the write finish before we read.
  @override
  Stream<List<ServerRoute>> watchRoutes(int workspaceId) {
    late final StreamController<List<ServerRoute>> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    Timer? debounce;
    var cancelled = false;
    var loading = false;
    var changedWhileLoading = false;

    Future<void> reload() async {
      if (loading) {
        changedWhileLoading = true;
        return;
      }
      loading = true;
      try {
        do {
          changedWhileLoading = false;
          final routes = await loadRoutes(workspaceId);
          if (!cancelled) controller.add(routes);
        } while (changedWhileLoading && !cancelled);
      } catch (error, stack) {
        if (!cancelled) controller.addError(error, stack);
      } finally {
        loading = false;
      }
    }

    void scheduleReload() {
      if (cancelled) return;
      debounce?.cancel();
      debounce = Timer(_debounce, reload);
    }

    controller = StreamController<List<ServerRoute>>(
      onListen: () {
        // Each watch also emits once on subscribe, which gives us the
        // initial load; the debounce folds the four into a single reload.
        subscriptions.addAll([
          _db.select(_db.endpoints).watch().listen((_) => scheduleReload()),
          _db.select(_db.endpointKeyValues).watch().listen((_) => scheduleReload()),
          _db.select(_db.scenarios).watch().listen((_) => scheduleReload()),
          _db.select(_db.scenarioHeaders).watch().listen((_) => scheduleReload()),
        ]);
      },
      onCancel: () async {
        cancelled = true;
        debounce?.cancel();
        await Future.wait(subscriptions.map((s) => s.cancel()));
      },
    );
    return controller.stream;
  }

  @override
  Future<List<ServerRoute>> loadRoutes(int workspaceId) async {
    final endpoints = await (_db.select(_db.endpoints)
          ..where((e) => e.workspaceId.equals(workspaceId) & e.enabled.equals(true))
          ..orderBy([
            (e) => OrderingTerm.asc(e.path),
            (e) => OrderingTerm.asc(e.method),
          ]))
        .get();
    if (endpoints.isEmpty) return const [];

    final endpointIds = endpoints.map((e) => e.id).toList();

    final keyValues = await (_db.select(_db.endpointKeyValues)
          ..where((k) => k.endpointId.isIn(endpointIds))
          ..orderBy([
            (k) => OrderingTerm.asc(k.sortOrder),
            (k) => OrderingTerm.asc(k.id),
          ]))
        .get();

    final scenarios = await (_db.select(_db.scenarios)
          ..where((s) => s.endpointId.isIn(endpointIds))
          ..orderBy([
            (s) => OrderingTerm.asc(s.sortOrder),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .get();

    final scenarioIds = scenarios.map((s) => s.id).toList();
    final scenarioHeaders = scenarioIds.isEmpty
        ? <ScenarioHeaderRow>[]
        : await (_db.select(_db.scenarioHeaders)
              ..where((h) => h.scenarioId.isIn(scenarioIds))
              ..orderBy([
                (h) => OrderingTerm.asc(h.sortOrder),
                (h) => OrderingTerm.asc(h.id),
              ]))
            .get();

    return buildServerRoutes(
      endpoints: endpoints,
      keyValues: keyValues,
      scenarios: scenarios,
      scenarioHeaders: scenarioHeaders,
    );
  }
}

/// Turns database rows into the engine's routes. Only effective values
/// survive: disabled or unnamed headers are dropped, and query parameters
/// are left out (they are documentation, not enforced).
List<ServerRoute> buildServerRoutes({
  required List<EndpointRow> endpoints,
  required List<EndpointKeyValueRow> keyValues,
  required List<ScenarioRow> scenarios,
  required List<ScenarioHeaderRow> scenarioHeaders,
}) {
  bool usable(String name, bool enabled) => enabled && name.trim().isNotEmpty;

  final kvByEndpoint = <int, List<EndpointKeyValueRow>>{};
  for (final k in keyValues) {
    (kvByEndpoint[k.endpointId] ??= []).add(k);
  }
  final scenariosByEndpoint = <int, List<ScenarioRow>>{};
  for (final s in scenarios) {
    (scenariosByEndpoint[s.endpointId] ??= []).add(s);
  }
  final headersByScenario = <int, List<ScenarioHeaderRow>>{};
  for (final h in scenarioHeaders) {
    (headersByScenario[h.scenarioId] ??= []).add(h);
  }

  return [
    for (final ep in endpoints)
      ServerRoute(
        endpointId: ep.id,
        method: ep.method.label,
        path: ep.path,
        statusCode: ep.statusCode,
        delayMs: ep.delayMs,
        contentType: ep.contentType,
        body: ep.responseBody,
        headers: [
          for (final k in kvByEndpoint[ep.id] ?? const <EndpointKeyValueRow>[])
            if (k.kind == KeyValueKind.responseHeader &&
                usable(k.name, k.enabled))
              ServerHeader(k.name.trim(), k.value),
        ],
        requiredHeaders: [
          for (final k in kvByEndpoint[ep.id] ?? const <EndpointKeyValueRow>[])
            if (k.kind == KeyValueKind.requestHeader &&
                usable(k.name, k.enabled))
              ServerHeader(k.name.trim(), k.value),
        ],
        expectedBody: ep.expectedRequestBody ?? '',
        requiresBearer: ep.authType == AuthType.bearer,
        bearerToken: ep.authToken.trim(),
        scenarios: [
          for (final s in scenariosByEndpoint[ep.id] ?? const <ScenarioRow>[])
            ServerScenario(
              name: s.name,
              statusCode: s.statusCode,
              delayMs: s.delayMs,
              contentType: s.contentType,
              body: s.responseBody,
              isActive: s.isActive,
              headers: [
                for (final h
                    in headersByScenario[s.id] ?? const <ScenarioHeaderRow>[])
                  if (usable(h.name, h.enabled)) ServerHeader(h.name.trim(), h.value),
              ],
            ),
        ],
      ),
  ];
}
