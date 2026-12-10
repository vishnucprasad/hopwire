import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/features/scenarios/domain/scenario.dart';
import 'package:hopwire/features/scenarios/domain/scenario_list_logic.dart';

ScenarioSummary sc(int id, {bool active = false}) => ScenarioSummary(
      id: id,
      endpointId: 1,
      name: 'S$id',
      statusCode: 200,
      delayMs: 0,
      isActive: active,
    );

void main() {
  group('resolveSelectedScenarioId', () {
    test('is null for an empty list', () {
      expect(resolveSelectedScenarioId(const [], 3), isNull);
    });

    test('keeps the user\'s choice if it still exists', () {
      expect(resolveSelectedScenarioId([sc(1), sc(2, active: true)], 1), 1);
    });

    test('falls back to the active scenario', () {
      expect(resolveSelectedScenarioId([sc(1), sc(2, active: true)], null), 2);
      expect(resolveSelectedScenarioId([sc(1), sc(2, active: true)], 99), 2);
    });

    test('falls back to the first scenario when none is active', () {
      expect(resolveSelectedScenarioId([sc(5), sc(6)], null), 5);
    });
  });

  group('activeScenarioOf', () {
    test('returns the active scenario', () {
      expect(activeScenarioOf([sc(1), sc(2, active: true)])!.id, 2);
    });

    test('is null when none is active', () {
      expect(activeScenarioOf([sc(1), sc(2)]), isNull);
      expect(activeScenarioOf(const []), isNull);
    });
  });
}
