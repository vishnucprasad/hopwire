import 'package:flutter/foundation.dart';
import 'package:hopwire/core/database/enums.dart';

/// One query param or header row. Position in the list is its order.
@immutable
class KeyValueItem {
  const KeyValueItem({
    required this.name,
    this.value = '',
    this.description = '',
    this.enabled = true,
  });

  final String name;
  final String value;
  final String description;
  final bool enabled;

  KeyValueItem copyWith({
    String? name,
    String? value,
    String? description,
    bool? enabled,
  }) {
    return KeyValueItem(
      name: name ?? this.name,
      value: value ?? this.value,
      description: description ?? this.description,
      enabled: enabled ?? this.enabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KeyValueItem &&
      other.name == name &&
      other.value == value &&
      other.description == description &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(name, value, description, enabled);
}

/// Lightweight row for the endpoint list pane.
@immutable
class EndpointSummary {
  const EndpointSummary({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.method,
    required this.path,
    required this.enabled,
    required this.statusCode,
  });

  final int id;
  final int workspaceId;
  final String name;
  final HttpMethod method;
  final String path;
  final bool enabled;
  final int statusCode;

  /// Name if set, otherwise `GET /api/products`.
  String get displayName => name.isNotEmpty ? name : '${method.label} $path';
}

/// A full endpoint definition: route, request expectations, default response.
@immutable
class Endpoint {
  const Endpoint({
    required this.id,
    required this.workspaceId,
    required this.method,
    required this.path,
    required this.createdAt,
    required this.updatedAt,
    this.name = '',
    this.description = '',
    this.enabled = true,
    this.expectedRequestBody = '',
    this.authType = AuthType.none,
    this.authToken = '',
    this.statusCode = 200,
    this.delayMs = 0,
    this.contentType = 'application/json',
    this.responseBody = '{}',
    this.queryParams = const [],
    this.requestHeaders = const [],
    this.responseHeaders = const [],
  });

  final int id;
  final int workspaceId;
  final String name;
  final String description;
  final HttpMethod method;
  final String path;
  final bool enabled;

  /// Expected request body; empty string means "no expectation".
  final String expectedRequestBody;

  /// Authentication the request must carry. For [AuthType.bearer], an empty
  /// [authToken] accepts any non-empty bearer token.
  final AuthType authType;
  final String authToken;

  final int statusCode;
  final int delayMs;
  final String contentType;
  final String responseBody;

  final List<KeyValueItem> queryParams;
  final List<KeyValueItem> requestHeaders;
  final List<KeyValueItem> responseHeaders;

  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayName => name.isNotEmpty ? name : '${method.label} $path';

  Endpoint copyWith({
    String? name,
    String? description,
    HttpMethod? method,
    String? path,
    bool? enabled,
    String? expectedRequestBody,
    AuthType? authType,
    String? authToken,
    int? statusCode,
    int? delayMs,
    String? contentType,
    String? responseBody,
    List<KeyValueItem>? queryParams,
    List<KeyValueItem>? requestHeaders,
    List<KeyValueItem>? responseHeaders,
  }) {
    return Endpoint(
      id: id,
      workspaceId: workspaceId,
      createdAt: createdAt,
      updatedAt: updatedAt,
      name: name ?? this.name,
      description: description ?? this.description,
      method: method ?? this.method,
      path: path ?? this.path,
      enabled: enabled ?? this.enabled,
      expectedRequestBody: expectedRequestBody ?? this.expectedRequestBody,
      authType: authType ?? this.authType,
      authToken: authToken ?? this.authToken,
      statusCode: statusCode ?? this.statusCode,
      delayMs: delayMs ?? this.delayMs,
      contentType: contentType ?? this.contentType,
      responseBody: responseBody ?? this.responseBody,
      queryParams: queryParams ?? this.queryParams,
      requestHeaders: requestHeaders ?? this.requestHeaders,
      responseHeaders: responseHeaders ?? this.responseHeaders,
    );
  }

  /// Value equality over every field, so the editor can detect unsaved
  /// changes by comparing a draft with the saved endpoint.
  @override
  bool operator ==(Object other) =>
      other is Endpoint &&
      other.id == id &&
      other.workspaceId == workspaceId &&
      other.name == name &&
      other.description == description &&
      other.method == method &&
      other.path == path &&
      other.enabled == enabled &&
      other.expectedRequestBody == expectedRequestBody &&
      other.authType == authType &&
      other.authToken == authToken &&
      other.statusCode == statusCode &&
      other.delayMs == delayMs &&
      other.contentType == contentType &&
      other.responseBody == responseBody &&
      listEquals(other.queryParams, queryParams) &&
      listEquals(other.requestHeaders, requestHeaders) &&
      listEquals(other.responseHeaders, responseHeaders) &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hashAll([
        id,
        workspaceId,
        name,
        description,
        method,
        path,
        enabled,
        expectedRequestBody,
        authType,
        authToken,
        statusCode,
        delayMs,
        contentType,
        responseBody,
        Object.hashAll(queryParams),
        Object.hashAll(requestHeaders),
        Object.hashAll(responseHeaders),
        createdAt,
        updatedAt,
      ]);
}

/// A rule violation the user can fix (bad path, duplicate route, invalid
/// status code). [message] is safe to show in the UI.
class EndpointException implements Exception {
  const EndpointException(this.message);

  final String message;

  @override
  String toString() => 'EndpointException: $message';
}
