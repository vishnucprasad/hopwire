import 'package:flutter/foundation.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart'
    show KeyValueItem;

/// Lightweight row for the scenario list.
@immutable
class ScenarioSummary {
  const ScenarioSummary({
    required this.id,
    required this.endpointId,
    required this.name,
    required this.statusCode,
    required this.delayMs,
    required this.isActive,
  });

  final int id;
  final int endpointId;
  final String name;
  final int statusCode;
  final int delayMs;
  final bool isActive;
}

/// An alternative response for an endpoint. The active scenario (at most
/// one per endpoint) decides what the mock server answers; with none
/// active, the endpoint's default response is used.
@immutable
class Scenario {
  const Scenario({
    required this.id,
    required this.endpointId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.statusCode = 200,
    this.delayMs = 0,
    this.contentType = 'application/json',
    this.responseBody = '{}',
    this.headers = const [],
    this.isActive = false,
    this.sortOrder = 0,
  });

  final int id;
  final int endpointId;
  final String name;
  final String description;
  final int statusCode;
  final int delayMs;
  final String contentType;
  final String responseBody;
  final List<KeyValueItem> headers;

  /// Changed through the repository's `setActive`, never through `save`.
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Scenario copyWith({
    String? name,
    String? description,
    int? statusCode,
    int? delayMs,
    String? contentType,
    String? responseBody,
    List<KeyValueItem>? headers,
    bool? isActive,
  }) {
    return Scenario(
      id: id,
      endpointId: endpointId,
      sortOrder: sortOrder,
      createdAt: createdAt,
      updatedAt: updatedAt,
      name: name ?? this.name,
      description: description ?? this.description,
      statusCode: statusCode ?? this.statusCode,
      delayMs: delayMs ?? this.delayMs,
      contentType: contentType ?? this.contentType,
      responseBody: responseBody ?? this.responseBody,
      headers: headers ?? this.headers,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Value equality over every field, for unsaved-change detection.
  @override
  bool operator ==(Object other) =>
      other is Scenario &&
      other.id == id &&
      other.endpointId == endpointId &&
      other.name == name &&
      other.description == description &&
      other.statusCode == statusCode &&
      other.delayMs == delayMs &&
      other.contentType == contentType &&
      other.responseBody == responseBody &&
      listEquals(other.headers, headers) &&
      other.isActive == isActive &&
      other.sortOrder == sortOrder &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hashAll([
        id,
        endpointId,
        name,
        description,
        statusCode,
        delayMs,
        contentType,
        responseBody,
        Object.hashAll(headers),
        isActive,
        sortOrder,
        createdAt,
        updatedAt,
      ]);
}

/// A rule violation the user can fix. [message] is safe to show in the UI.
class ScenarioException implements Exception {
  const ScenarioException(this.message);

  final String message;

  @override
  String toString() => 'ScenarioException: $message';
}
