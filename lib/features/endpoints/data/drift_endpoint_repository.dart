import 'package:drift/drift.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_repository.dart';
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';

class DriftEndpointRepository implements EndpointRepository {
  DriftEndpointRepository(this._db);

  final AppDatabase _db;

  // ── Reads ──────────────────────────────────────────────────────────

  @override
  Stream<List<EndpointSummary>> watchSummaries(int workspaceId) {
    final query = _db.select(_db.endpoints)
      ..where((e) => e.workspaceId.equals(workspaceId))
      ..orderBy([
        (e) => OrderingTerm.asc(e.path),
        (e) => OrderingTerm.asc(e.method),
      ]);
    return query.watch().map(
      (rows) => rows
          .map(
            (r) => EndpointSummary(
              id: r.id,
              workspaceId: r.workspaceId,
              name: r.name,
              method: r.method,
              path: r.path,
              enabled: r.enabled,
              statusCode: r.statusCode,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<Endpoint?> getById(int id) async {
    final row = await (_db.select(
      _db.endpoints,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if (row == null) return null;

    final kvs =
        await (_db.select(_db.endpointKeyValues)
              ..where((k) => k.endpointId.equals(id))
              ..orderBy([
                (k) => OrderingTerm.asc(k.sortOrder),
                (k) => OrderingTerm.asc(k.id),
              ]))
            .get();

    List<KeyValueItem> of(KeyValueKind kind) => kvs
        .where((k) => k.kind == kind)
        .map(
          (k) => KeyValueItem(
            name: k.name,
            value: k.value,
            description: k.description,
            enabled: k.enabled,
          ),
        )
        .toList();

    return Endpoint(
      id: row.id,
      workspaceId: row.workspaceId,
      name: row.name,
      description: row.description,
      method: row.method,
      path: row.path,
      enabled: row.enabled,
      authType: row.authType, // auth (1/5): read
      authToken: row.authToken, // auth
      expectedRequestBody: row.expectedRequestBody ?? '',
      statusCode: row.statusCode,
      delayMs: row.delayMs,
      contentType: row.contentType,
      responseBody: row.responseBody,
      queryParams: of(KeyValueKind.query),
      requestHeaders: of(KeyValueKind.requestHeader),
      responseHeaders: of(KeyValueKind.responseHeader),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  // ── Validation ─────────────────────────────────────────────────────

  Future<bool> _routeExists(
    int workspaceId,
    HttpMethod method,
    String path, {
    int? excludeId,
  }) async {
    // The table is small and scoped to one workspace, so filter in Dart.
    final rows = await (_db.select(
      _db.endpoints,
    )..where((e) => e.workspaceId.equals(workspaceId))).get();
    return rows.any(
      (r) => r.id != excludeId && r.method == method && r.path == path,
    );
  }

  /// Throws [EndpointException] on any rule violation; otherwise returns a
  /// cleaned copy (normalized path, trimmed text).
  Future<Endpoint> _validated(Endpoint e) async {
    final pathError = EndpointRules.validatePath(e.path);
    if (pathError != null) throw EndpointException(pathError);

    final statusError = EndpointRules.validateStatusCode(e.statusCode);
    if (statusError != null) throw EndpointException(statusError);

    final delayError = EndpointRules.validateDelay(e.delayMs);
    if (delayError != null) throw EndpointException(delayError);

    final contentType = e.contentType.trim();
    if (contentType.isEmpty) {
      throw const EndpointException('Enter a content type.');
    }

    // auth (2/5): reject tokens with spaces
    final tokenError = EndpointRules.validateAuthToken(e.authType, e.authToken);
    if (tokenError != null) throw EndpointException(tokenError);

    final path = EndpointRules.normalizePath(e.path);
    final exists = await _routeExists(
      e.workspaceId,
      e.method,
      path,
      excludeId: e.id == 0 ? null : e.id,
    );
    if (exists) {
      throw EndpointException(
        'A ${e.method.label} $path endpoint already exists in this workspace.',
      );
    }

    return e.copyWith(
      path: path,
      name: e.name.trim(),
      contentType: contentType,
      authToken: e.authToken.trim(), // auth (3/5): trim
    );
  }

  // ── Writes ─────────────────────────────────────────────────────────

  Future<void> _insertKeyValues(Endpoint e) async {
    final companions = <EndpointKeyValuesCompanion>[];

    void add(KeyValueKind kind, List<KeyValueItem> items) {
      var order = 0;
      for (final item in items) {
        final name = item.name.trim();
        if (name.isEmpty) continue; // blank editor rows are not saved
        companions.add(
          EndpointKeyValuesCompanion.insert(
            endpointId: e.id,
            kind: kind,
            name: name,
            value: Value(item.value),
            description: Value(item.description),
            enabled: Value(item.enabled),
            sortOrder: Value(order++),
          ),
        );
      }
    }

    add(KeyValueKind.query, e.queryParams);
    add(KeyValueKind.requestHeader, e.requestHeaders);
    add(KeyValueKind.responseHeader, e.responseHeaders);

    await _db.batch((b) => b.insertAll(_db.endpointKeyValues, companions));
  }

  @override
  Future<Endpoint> create({
    required int workspaceId,
    required HttpMethod method,
    required String path,
    String name = '',
  }) async {
    final now = DateTime.now();
    final valid = await _validated(
      Endpoint(
        id: 0,
        workspaceId: workspaceId,
        method: method,
        path: path,
        name: name,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final id = await _db
        .into(_db.endpoints)
        .insert(
          EndpointsCompanion.insert(
            workspaceId: workspaceId,
            method: method,
            path: valid.path,
            name: Value(valid.name),
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<Endpoint> save(Endpoint endpoint) {
    return _db.transaction(() async {
      final valid = await _validated(endpoint);

      final updated =
          await (_db.update(
            _db.endpoints,
          )..where((e) => e.id.equals(valid.id))).write(
            EndpointsCompanion(
              name: Value(valid.name),
              description: Value(valid.description),
              method: Value(valid.method),
              path: Value(valid.path),
              enabled: Value(valid.enabled),
              authType: Value(valid.authType), // auth (4/5): write
              authToken: Value(valid.authToken), // auth
              expectedRequestBody: Value(
                valid.expectedRequestBody.trim().isEmpty
                    ? null
                    : valid.expectedRequestBody,
              ),
              statusCode: Value(valid.statusCode),
              delayMs: Value(valid.delayMs),
              contentType: Value(valid.contentType),
              responseBody: Value(valid.responseBody),
              updatedAt: Value(DateTime.now()),
            ),
          );
      if (updated == 0) {
        throw const EndpointException('This endpoint no longer exists.');
      }

      await (_db.delete(
        _db.endpointKeyValues,
      )..where((k) => k.endpointId.equals(valid.id))).go();
      await _insertKeyValues(valid);

      return (await getById(valid.id))!;
    });
  }

  @override
  Future<Endpoint> duplicate(int id) {
    return _db.transaction(() async {
      final original = await getById(id);
      if (original == null) {
        throw const EndpointException('This endpoint no longer exists.');
      }

      // Find a free path: /x-copy, /x-copy-2, ...
      final taken =
          (await (_db.select(_db.endpoints)
                    ..where((e) => e.workspaceId.equals(original.workspaceId)))
                  .get())
              .where((r) => r.method == original.method)
              .map((r) => r.path)
              .toSet();
      var path = '${original.path}-copy';
      var n = 2;
      while (taken.contains(path)) {
        path = '${original.path}-copy-$n';
        n++;
      }

      final newId = await _db
          .into(_db.endpoints)
          .insert(
            EndpointsCompanion.insert(
              workspaceId: original.workspaceId,
              method: original.method,
              path: path,
              name: Value(
                original.name.isEmpty ? '' : '${original.name} (copy)',
              ),
              description: Value(original.description),
              enabled: Value(original.enabled),
              authType: Value(original.authType), // auth (5/5): copy
              authToken: Value(original.authToken), // auth
              expectedRequestBody: Value(
                original.expectedRequestBody.isEmpty
                    ? null
                    : original.expectedRequestBody,
              ),
              statusCode: Value(original.statusCode),
              delayMs: Value(original.delayMs),
              contentType: Value(original.contentType),
              responseBody: Value(original.responseBody),
            ),
          );

      final copy = await getById(newId);
      await _insertKeyValues(
        copy!.copyWith(
          queryParams: original.queryParams,
          requestHeaders: original.requestHeaders,
          responseHeaders: original.responseHeaders,
        ),
      );
      return (await getById(newId))!;
    });
  }

  @override
  Future<void> setEnabled(int id, bool enabled) async {
    await (_db.update(_db.endpoints)..where((e) => e.id.equals(id))).write(
      EndpointsCompanion(
        enabled: Value(enabled),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> delete(int id) async {
    await (_db.delete(_db.endpoints)..where((e) => e.id.equals(id))).go();
  }
}
