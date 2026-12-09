import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/domain/endpoint.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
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

  group('dirty tracking', () {
    Set<int> dirtyIds() => container.read(dirtyEndpointsProvider);

    test('an edit marks the endpoint dirty, a revert clears it', () async {
      final ep = await createEndpoint();
      final (editor, _) = await open(ep.id);
      expect(dirtyIds(), isEmpty);

      editor.edit((d) => d.copyWith(statusCode: 404));
      expect(dirtyIds(), {ep.id});

      editor.edit((d) => d.copyWith(statusCode: 200));
      expect(dirtyIds(), isEmpty);
    });

    test('discard clears the flag', () async {
      final ep = await createEndpoint();
      final (editor, _) = await open(ep.id);

      editor.edit((d) => d.copyWith(name: 'x'));
      editor.discard();

      expect(dirtyIds(), isEmpty);
    });

    test('a successful save clears the flag, a rejected one keeps it',
        () async {
      await createEndpoint('/taken');
      final ep = await createEndpoint('/mine');
      final (editor, _) = await open(ep.id);

      editor.edit((d) => d.copyWith(path: '/taken'));
      await editor.save();
      expect(dirtyIds(), {ep.id}); // rejected: still dirty

      editor.edit((d) => d.copyWith(path: '/free'));
      await editor.save();
      expect(dirtyIds(), isEmpty);
    });

    test('tracks several endpoints independently', () async {
      final a = await createEndpoint('/a');
      final b = await createEndpoint('/b');
      final (editorA, _) = await open(a.id);
      final (editorB, _) = await open(b.id);

      editorA.edit((d) => d.copyWith(name: 'A'));
      editorB.edit((d) => d.copyWith(name: 'B'));
      expect(dirtyIds(), {a.id, b.id});

      editorA.discard();
      expect(dirtyIds(), {b.id});
    });
  });
}
