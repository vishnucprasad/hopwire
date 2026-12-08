import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int workspaceId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    workspaceId = (await db.select(db.workspaces).getSingle()).id;
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Endpoint> createEndpoint([String path = '/api/products']) {
    return container.read(endpointRepositoryProvider).create(
          workspaceId: workspaceId,
          method: HttpMethod.get,
          path: path,
        );
  }

  /// Loads the editor and returns helpers for reading its state.
  Future<(EndpointEditor, EndpointEditorState Function())> open(int id) async {
    await container.read(endpointEditorProvider(id).future);
    return (
      container.read(endpointEditorProvider(id).notifier),
      () => container.read(endpointEditorProvider(id)).requireValue,
    );
  }

  test('starts clean: draft equals saved', () async {
    final ep = await createEndpoint();
    final (_, state) = await open(ep.id);

    expect(state().isDirty, isFalse);
    expect(state().draft, ep);
  });

  test('editing makes it dirty, and reverting the edit makes it clean',
      () async {
    final ep = await createEndpoint();
    final (editor, state) = await open(ep.id);

    editor.edit((d) => d.copyWith(statusCode: 404));
    expect(state().isDirty, isTrue);

    editor.edit((d) => d.copyWith(statusCode: 200));
    expect(state().isDirty, isFalse);
  });

  test('discard restores the saved endpoint', () async {
    final ep = await createEndpoint();
    final (editor, state) = await open(ep.id);

    editor.edit((d) => d.copyWith(name: 'Changed', delayMs: 500));
    editor.discard();

    expect(state().isDirty, isFalse);
    expect(state().draft.name, '');
    expect(state().draft.delayMs, 0);
  });

  test('save persists, clears dirty and uses the normalized path', () async {
    final ep = await createEndpoint();
    final (editor, state) = await open(ep.id);

    editor.edit((d) => d.copyWith(path: 'api/items/', name: '  Items  '));
    await editor.save();

    expect(state().isDirty, isFalse);
    expect(state().error, isNull);
    expect(state().draft.path, '/api/items');
    expect(state().draft.name, 'Items');

    final stored = await container.read(endpointRepositoryProvider).getById(ep.id);
    expect(stored!.path, '/api/items');
  });

  test('a rejected save keeps the draft and exposes the error', () async {
    await createEndpoint('/taken');
    final ep = await createEndpoint('/mine');
    final (editor, state) = await open(ep.id);

    editor.edit((d) => d.copyWith(path: '/taken'));
    await editor.save();

    expect(state().isDirty, isTrue);
    expect(state().saving, isFalse);
    expect(state().error, contains('already exists'));
    expect(state().draft.path, '/taken');
  });

  test('editing again clears the previous error', () async {
    await createEndpoint('/taken');
    final ep = await createEndpoint('/mine');
    final (editor, state) = await open(ep.id);

    editor.edit((d) => d.copyWith(path: '/taken'));
    await editor.save();
    expect(state().error, isNotNull);

    editor.edit((d) => d.copyWith(path: '/free'));
    expect(state().error, isNull);
  });

  test('saving with no changes does nothing', () async {
    final ep = await createEndpoint();
    final (editor, state) = await open(ep.id);

    await editor.save();

    expect(state().saved.updatedAt, ep.updatedAt);
  });

  test('setEnabled applies immediately and is not an unsaved change',
      () async {
    final ep = await createEndpoint();
    final (editor, state) = await open(ep.id);

    await editor.setEnabled(false);

    expect(state().saved.enabled, isFalse);
    expect(state().draft.enabled, isFalse);
    expect(state().isDirty, isFalse);
    expect((await container.read(endpointRepositoryProvider).getById(ep.id))!.enabled,
        isFalse);
  });

  test('picks up an enable/disable done elsewhere, such as the list menu',
      () async {
    final ep = await createEndpoint();
    final (_, state) = await open(ep.id);

    await container.read(endpointRepositoryProvider).setEnabled(ep.id, false);
    // Let the summaries stream deliver the change.
    for (var i = 0; i < 20 && state().saved.enabled; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    expect(state().saved.enabled, isFalse);
    expect(state().draft.enabled, isFalse);
    expect(state().isDirty, isFalse);
  });
}
