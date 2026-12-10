import 'package:drift/drift.dart';
import 'package:hopwire/core/database/enums.dart';

// Schema follows the project's data model:
//
//   Workspace ─┬─< Endpoint ─┬─< EndpointKeyValue (query / headers)
//              │             ├─< Scenario
//              │             └─< RequestHistoryEntry (kept if endpoint deleted)
//              └─< RequestHistoryEntry
//   AppSetting (key/value)
//
// Generated row classes are named `*Row` so the domain layer can own the
// plain names (`Workspace`, `Endpoint`, ...).
//
// JSON request/response bodies are stored as TEXT: they stay flexible, while
// everything we filter or sort on is a real column.

@DataClassName('WorkspaceRow')
class Workspaces extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('EndpointRow')
class Endpoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workspaceId =>
      integer().references(Workspaces, #id, onDelete: KeyAction.cascade)();

  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get method => textEnum<HttpMethod>()();
  TextColumn get path => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  // Request expectations (query params / headers live in EndpointKeyValues).
  TextColumn get expectedRequestBody => text().nullable()();

  // Authentication a request must carry. For bearer auth, an empty token
  // means "any non-empty bearer token is accepted".
  TextColumn get authType =>
      textEnum<AuthType>().withDefault(const Constant('none'))();
  TextColumn get authToken => text().withDefault(const Constant(''))();

  // Default response.
  IntColumn get statusCode => integer().withDefault(const Constant(200))();
  IntColumn get delayMs => integer().withDefault(const Constant(0))();
  TextColumn get contentType =>
      text().withDefault(const Constant('application/json'))();
  TextColumn get responseBody => text().withDefault(const Constant('{}'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// A route is unique per workspace: one `GET /api/products`.
  @override
  List<Set<Column>> get uniqueKeys => [
        {workspaceId, method, path},
      ];
}

@DataClassName('EndpointKeyValueRow')
class EndpointKeyValues extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get endpointId =>
      integer().references(Endpoints, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<KeyValueKind>()();

  TextColumn get name => text()();
  TextColumn get value => text().withDefault(const Constant(''))();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('ScenarioRow')
class Scenarios extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get endpointId =>
      integer().references(Endpoints, #id, onDelete: KeyAction.cascade)();

  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get statusCode => integer().withDefault(const Constant(200))();
  IntColumn get delayMs => integer().withDefault(const Constant(0))();
  TextColumn get contentType =>
      text().withDefault(const Constant('application/json'))();
  TextColumn get responseBody => text().withDefault(const Constant('{}'))();

  /// At most one scenario per endpoint is active (enforced in the
  /// repository, not in SQL).
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Response headers of a scenario.
@DataClassName('ScenarioHeaderRow')
class ScenarioHeaders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get scenarioId =>
      integer().references(Scenarios, #id, onDelete: KeyAction.cascade)();

  TextColumn get name => text()();
  TextColumn get value => text().withDefault(const Constant(''))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('RequestHistoryRow')
@TableIndex(name: 'request_history_timestamp', columns: {#timestamp})
class RequestHistoryEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  // Deleting a workspace/endpoint keeps the log (links become null).
  IntColumn get workspaceId => integer()
      .nullable()
      .references(Workspaces, #id, onDelete: KeyAction.setNull)();
  IntColumn get endpointId => integer()
      .nullable()
      .references(Endpoints, #id, onDelete: KeyAction.setNull)();

  TextColumn get source => textEnum<RequestSource>()();

  // Plain text: external clients can send any method, not just the five
  // that endpoints support.
  TextColumn get method => text()();
  TextColumn get path => text()();
  TextColumn get queryString => text().withDefault(const Constant(''))();

  TextColumn get requestHeaders => text().withDefault(const Constant('{}'))();
  TextColumn get requestBody => text().nullable()();

  IntColumn get statusCode => integer()();
  TextColumn get responseHeaders => text().withDefault(const Constant('{}'))();
  TextColumn get responseBody => text().nullable()();

  IntColumn get durationMs => integer()();
  IntColumn get responseSizeBytes => integer().withDefault(const Constant(0))();

  /// Stored with second precision; order by `id` for strict ordering.
  DateTimeColumn get timestamp => dateTime().withDefault(currentDateAndTime)();
}

/// Simple key/value store for preferences (theme, host, port, editor
/// font size, indent size...).
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
