import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dirty_endpoints_provider.g.dart';

/// Ids of endpoints whose editor has unsaved edits. Written by
/// [EndpointEditor] after every change; read by the list (marker) and by
/// the quit prompt.
@Riverpod(keepAlive: true)
class DirtyEndpoints extends _$DirtyEndpoints {
  @override
  Set<int> build() => const {};

  void mark(int id, {required bool dirty}) {
    if (dirty == state.contains(id)) return;
    state = dirty ? {...state, id} : ({...state}..remove(id));
  }
}
