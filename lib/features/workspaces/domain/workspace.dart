import 'package:flutter/foundation.dart';

@immutable
class Workspace {
  const Workspace({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Workspace &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, name, createdAt, updatedAt);

  @override
  String toString() => 'Workspace($id, $name)';
}

/// A rule violation the user can fix (empty or duplicate name, deleting the
/// last workspace). [message] is safe to show in the UI.
class WorkspaceException implements Exception {
  const WorkspaceException(this.message);

  final String message;

  @override
  String toString() => 'WorkspaceException: $message';
}
