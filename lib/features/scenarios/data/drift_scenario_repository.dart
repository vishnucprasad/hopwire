import 'package:drift/drift.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart'
    show KeyValueItem;
import 'package:hopwire/features/endpoints/domain/endpoint_rules.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_repository.dart';
import 'package:hopwire/features/scenarios/domain/scenario_rules.dart';

class DriftScenarioRepository implements ScenarioRepository {
  DriftScenarioRepository(this._db);

  final AppDatabase _db;

  // ── Reads ──────────────────────────────────────────────────────────

  @override
  Stream<List<ScenarioSummary>> watchSummaries(int endpointId) {
    final query = _db.select(_db.scenarios)
      ..where((s) => s.endpointId.equals(endpointId))
      ..orderBy([
        (s) => OrderingTerm.asc(s.sortOrder),
        (s) => OrderingTerm.asc(s.id),
      ]);
    return query.watch().map(
          (rows) => rows
              .map(
                (r) => ScenarioSummary(
                  id: r.id,
                  endpointId: r.endpointId,
                  name: r.name,
                  statusCode: r.statusCode,
                  delayMs: r.delayMs,
                  isActive: r.isActive,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<Scenario?> getById(int id) async {
    final row = await (_db.select(_db.scenarios)..where((s) => s.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;

    final headers = await (_db.select(_db.scenarioHeaders)
          ..where((h) => h.scenarioId.equals(id))
          ..orderBy([
            (h) => OrderingTerm.asc(h.sortOrder),
            (h) => OrderingTerm.asc(h.id),
          ]))
        .get();

    return Scenario(
      id: row.id,
      endpointId: row.endpointId,
      name: row.name,
      description: row.description,
      statusCode: row.statusCode,
      delayMs: row.delayMs,
      contentType: row.contentType,
      responseBody: row.responseBody,
      headers: [
        for (final h in headers)
          KeyValueItem(name: h.name, value: h.value, enabled: h.enabled),
      ],
      isActive: row.isActive,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  // ── Validation ─────────────────────────────────────────────────────

  /// Throws [ScenarioException] on any rule violation; otherwise returns a
  /// cleaned copy (trimmed name and content type).
  Future<Scenario> _validated(Scenario s) async {
    final nameError = ScenarioRules.validateName(s.name);
    if (nameError != null) throw ScenarioException(nameError);

    final statusError = EndpointRules.validateStatusCode(s.statusCode);
    if (statusError != null) throw ScenarioException(statusError);

    final delayError = EndpointRules.validateDelay(s.delayMs);
    if (delayError != null) throw ScenarioException(delayError);

    final contentType = s.contentType.trim();
    if (contentType.isEmpty) {
      throw const ScenarioException('Enter a content type.');
    }

    final name = s.name.trim();
    final siblings = await (_db.select(_db.scenarios)
          ..where((x) => x.endpointId.equals(s.endpointId)))
        .get();
    final clash = siblings.any(
      (r) => r.id != s.id && r.name.toLowerCase() == name.toLowerCase(),
    );
    if (clash) {
      throw const ScenarioException(
        'A scenario with this name already exists for this endpoint.',
      );
    }

    return s.copyWith(name: name, contentType: contentType);
  }

  // ── Writes ─────────────────────────────────────────────────────────

  Future<void> _insertHeaders(int scenarioId, List<KeyValueItem> headers) async {
    final companions = <ScenarioHeadersCompanion>[];
    var order = 0;
    for (final h in headers) {
      final name = h.name.trim();
      if (name.isEmpty) continue; // blank editor rows are not saved
      companions.add(
        ScenarioHeadersCompanion.insert(
          scenarioId: scenarioId,
          name: name,
          value: Value(h.value),
          enabled: Value(h.enabled),
          sortOrder: Value(order++),
        ),
      );
    }
    await _db.batch((b) => b.insertAll(_db.scenarioHeaders, companions));
  }

  Future<List<KeyValueItem>> _endpointResponseHeaders(int endpointId) async {
    final rows = await (_db.select(_db.endpointKeyValues)
          ..where((k) => k.endpointId.equals(endpointId))
          ..orderBy([
            (k) => OrderingTerm.asc(k.sortOrder),
            (k) => OrderingTerm.asc(k.id),
          ]))
        .get();
    return [
      for (final k in rows)
        if (k.kind == KeyValueKind.responseHeader)
          KeyValueItem(name: k.name, value: k.value, enabled: k.enabled),
    ];
  }

  Future<int> _nextSortOrder(int endpointId) async {
    final rows = await (_db.select(_db.scenarios)
          ..where((s) => s.endpointId.equals(endpointId)))
        .get();
    if (rows.isEmpty) return 0;
    return rows.map((r) => r.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
  }

  @override
  Future<Scenario> create({
    required int endpointId,
    required String name,
    String description = '',
    int? statusCode,
    int? delayMs,
    String? contentType,
    String? responseBody,
    List<KeyValueItem>? headers,
  }) {
    return _db.transaction(() async {
      final endpoint = await (_db.select(_db.endpoints)
            ..where((e) => e.id.equals(endpointId)))
          .getSingleOrNull();
      if (endpoint == null) {
        throw const ScenarioException('This endpoint no longer exists.');
      }

      final now = DateTime.now();
      final valid = await _validated(
        Scenario(
          id: 0,
          endpointId: endpointId,
          name: name,
          description: description,
          statusCode: statusCode ?? endpoint.statusCode,
          delayMs: delayMs ?? endpoint.delayMs,
          contentType: contentType ?? endpoint.contentType,
          responseBody: responseBody ?? endpoint.responseBody,
          headers: headers ?? await _endpointResponseHeaders(endpointId),
          createdAt: now,
          updatedAt: now,
        ),
      );

      final id = await _db.into(_db.scenarios).insert(
            ScenariosCompanion.insert(
              endpointId: endpointId,
              name: valid.name,
              description: Value(valid.description),
              statusCode: Value(valid.statusCode),
              delayMs: Value(valid.delayMs),
              contentType: Value(valid.contentType),
              responseBody: Value(valid.responseBody),
              sortOrder: Value(await _nextSortOrder(endpointId)),
            ),
          );
      await _insertHeaders(id, valid.headers);
      return (await getById(id))!;
    });
  }

  @override
  Future<Scenario> save(Scenario scenario) {
    return _db.transaction(() async {
      final valid = await _validated(scenario);

      final updated = await (_db.update(_db.scenarios)
            ..where((s) => s.id.equals(valid.id)))
          .write(
        ScenariosCompanion(
          name: Value(valid.name),
          description: Value(valid.description),
          statusCode: Value(valid.statusCode),
          delayMs: Value(valid.delayMs),
          contentType: Value(valid.contentType),
          responseBody: Value(valid.responseBody),
          updatedAt: Value(DateTime.now()),
        ),
      );
      if (updated == 0) {
        throw const ScenarioException('This scenario no longer exists.');
      }

      await (_db.delete(_db.scenarioHeaders)
            ..where((h) => h.scenarioId.equals(valid.id)))
          .go();
      await _insertHeaders(valid.id, valid.headers);

      return (await getById(valid.id))!;
    });
  }

  @override
  Future<Scenario> duplicate(int id) {
    return _db.transaction(() async {
      final original = await getById(id);
      if (original == null) {
        throw const ScenarioException('This scenario no longer exists.');
      }

      final siblings = await (_db.select(_db.scenarios)
            ..where((s) => s.endpointId.equals(original.endpointId)))
          .get();
      final name = ScenarioRules.uniqueName(
        siblings.map((s) => s.name),
        '${original.name} (copy)',
      );

      final newId = await _db.into(_db.scenarios).insert(
            ScenariosCompanion.insert(
              endpointId: original.endpointId,
              name: name,
              description: Value(original.description),
              statusCode: Value(original.statusCode),
              delayMs: Value(original.delayMs),
              contentType: Value(original.contentType),
              responseBody: Value(original.responseBody),
              sortOrder: Value(await _nextSortOrder(original.endpointId)),
            ),
          );
      await _insertHeaders(newId, original.headers);
      return (await getById(newId))!;
    });
  }

  @override
  Future<void> setActive(int id) {
    return _db.transaction(() async {
      final row = await (_db.select(_db.scenarios)
            ..where((s) => s.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        throw const ScenarioException('This scenario no longer exists.');
      }
      await (_db.update(_db.scenarios)
            ..where((s) => s.endpointId.equals(row.endpointId)))
          .write(const ScenariosCompanion(isActive: Value(false)));
      await (_db.update(_db.scenarios)..where((s) => s.id.equals(id)))
          .write(const ScenariosCompanion(isActive: Value(true)));
    });
  }

  @override
  Future<void> clearActive(int endpointId) async {
    await (_db.update(_db.scenarios)
          ..where((s) => s.endpointId.equals(endpointId)))
        .write(const ScenariosCompanion(isActive: Value(false)));
  }

  @override
  Future<void> delete(int id) async {
    await (_db.delete(_db.scenarios)..where((s) => s.id.equals(id))).go();
  }
}
