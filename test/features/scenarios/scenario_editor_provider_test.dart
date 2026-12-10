import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/core/database/app_database.dart';
import 'package:hopwire/core/database/database_provider.dart';
import 'package:hopwire/core/database/enums.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_editor_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int endpointId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    final ws = (await db.select(db.workspaces).getSingle()).id;
    final endpoint = await container.read(endpointRepositoryProvider).create(
          workspaceId: ws,
          method: HttpMethod.get,
          path: '/api/products',
        );
    endpointId = endpoint.id;
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Scenario> createScenario(String name) => container
      .read(scenarioRepositoryProvider)
      .create(endpointId: endpointId, name: name);

  Future<(ScenarioEditor, ScenarioEditorState Function())> open(int id) async {
    await container.read(scenarioEditorProvider(id).future);
    return (
      container.read(scenarioEditorProvider(id).notifier),
      () => container.read(scenarioEditorProvider(id)).requireValue,
    );
  }

  Set<int> dirtyIds() => container.read(dirtyScenariosProvider);

  test('starts clean', () async {
    final s = await createScenario('Success');
    final (_, state) = await open(s.id);

    expect(state().isDirty, isFalse);
    expect(dirtyIds(), isEmpty);
  });

  test('editing makes it dirty, reverting makes it clean', () async {
    final s = await createScenario('Success');
    final (editor, state) = await open(s.id);

    editor.edit((d) => d.copyWith(statusCode: 404));
    expect(state().isDirty, isTrue);
    expect(dirtyIds(), {s.id});

    editor.edit((d) => d.copyWith(statusCode: 200));
    expect(state().isDirty, isFalse);
    expect(dirtyIds(), isEmpty);
  });

  test('discard restores the saved scenario', () async {
    final s = await createScenario('Success');
    final (editor, state) = await open(s.id);

    editor.edit((d) => d.copyWith(name: 'Changed', delayMs: 900));
    editor.discard();

    expect(state().isDirty, isFalse);
    expect(state().draft.name, 'Success');
    expect(state().draft.delayMs, 0);
    expect(dirtyIds(), isEmpty);
  });

  test('save persists, clears dirty and trims the name', () async {
    final s = await createScenario('Success');
    final (editor, state) = await open(s.id);

    editor.edit((d) => d.copyWith(name: '  Slow  ', delayMs: 2400));
    await editor.save();

    expect(state().isDirty, isFalse);
    expect(state().error, isNull);
    expect(state().draft.name, 'Slow');
    expect(dirtyIds(), isEmpty);

    final stored = (await container.read(scenarioRepositoryProvider).getById(s.id))!;
    expect(stored.name, 'Slow');
    expect(stored.delayMs, 2400);
  });

  test('a rejected save keeps the draft and exposes the error', () async {
    await createScenario('Taken');
    final s = await createScenario('Mine');
    final (editor, state) = await open(s.id);

    editor.edit((d) => d.copyWith(name: 'taken'));
    await editor.save();

    expect(state().isDirty, isTrue);
    expect(state().saving, isFalse);
    expect(state().error, contains('already exists'));
    expect(dirtyIds(), {s.id});
  });

  test('editing again clears the previous error', () async {
    await createScenario('Taken');
    final s = await createScenario('Mine');
    final (editor, state) = await open(s.id);

    editor.edit((d) => d.copyWith(name: 'Taken'));
    await editor.save();
    expect(state().error, isNotNull);

    editor.edit((d) => d.copyWith(name: 'Free'));
    expect(state().error, isNull);
  });

  test('activating the scenario elsewhere is not an unsaved change', () async {
    final s = await createScenario('Success');
    final (_, state) = await open(s.id);

    await container.read(scenarioRepositoryProvider).setActive(s.id);

    // The editor still holds the old isActive in both saved and draft, so
    // nothing looks edited.
    expect(state().isDirty, isFalse);
    expect(dirtyIds(), isEmpty);
  });

  test('saving after an outside activation keeps it active', () async {
    final s = await createScenario('Success');
    final (editor, state) = await open(s.id);

    await container.read(scenarioRepositoryProvider).setActive(s.id);
    editor.edit((d) => d.copyWith(statusCode: 202));
    await editor.save();

    expect(state().saved.isActive, isTrue);
    expect(state().saved.statusCode, 202);
  });

  test('tracks several scenarios independently', () async {
    final a = await createScenario('A');
    final b = await createScenario('B');
    final (editorA, _) = await open(a.id);
    final (editorB, _) = await open(b.id);

    editorA.edit((d) => d.copyWith(name: 'A2'));
    editorB.edit((d) => d.copyWith(name: 'B2'));
    expect(dirtyIds(), {a.id, b.id});

    editorA.discard();
    expect(dirtyIds(), {b.id});
  });

  group('validationError', () {
    Future<ScenarioEditorState Function()> editedState(
      Scenario Function(Scenario) change, {
      String name = 'Success',
    }) async {
      final s = await createScenario(name);
      final (editor, state) = await open(s.id);
      editor.edit(change);
      return state;
    }

    test('is null for a valid draft', () async {
      final state = await editedState((d) => d);
      expect(state().validationError, isNull);
    });

    test('flags an empty name', () async {
      final state = await editedState((d) => d.copyWith(name: ' '));
      expect(state().validationError, contains('name'));
    });

    test('flags a bad status code and delay', () async {
      expect(
        (await editedState((d) => d.copyWith(statusCode: 99)))().validationError,
        contains('Status'),
      );
      expect(
        (await editedState((d) => d.copyWith(delayMs: 70000), name: 'Other'))()
            .validationError,
        contains('Delay'),
      );
    });
  });
}
