import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/features/scenarios/domain/scenario_rules.dart';

void main() {
  group('validateName', () {
    test('accepts a normal name', () {
      expect(ScenarioRules.validateName('Server Error'), isNull);
    });

    test('rejects empty and blank names', () {
      expect(ScenarioRules.validateName(''), isNotNull);
      expect(ScenarioRules.validateName('   '), isNotNull);
    });

    test('rejects names over 80 characters', () {
      expect(ScenarioRules.validateName('x' * 81), contains('80'));
      expect(ScenarioRules.validateName('x' * 80), isNull);
    });
  });

  group('uniqueName', () {
    test('keeps the base name when it is free', () {
      expect(ScenarioRules.uniqueName(['Success'], 'Empty Response'),
          'Empty Response');
    });

    test('adds a counter when taken, ignoring case', () {
      expect(ScenarioRules.uniqueName(['server error'], 'Server Error'),
          'Server Error 2');
    });

    test('keeps counting past existing counters', () {
      expect(
        ScenarioRules.uniqueName(
          ['Custom', 'Custom 2', 'Custom 3'],
          'Custom',
        ),
        'Custom 4',
      );
    });
  });

  group('presets', () {
    test('error presets carry the right status codes', () {
      expect(ScenarioPreset.unauthorized.statusCode, 401);
      expect(ScenarioPreset.serverError.statusCode, 500);
      expect(ScenarioPreset.emptyResponse.responseBody, '[]');
    });

    test('success and custom copy the endpoint default', () {
      expect(ScenarioPreset.success.statusCode, isNull);
      expect(ScenarioPreset.success.responseBody, isNull);
      expect(ScenarioPreset.custom.statusCode, isNull);
    });

    test('all presets have distinct labels', () {
      final labels = ScenarioPreset.all.map((p) => p.label).toSet();
      expect(labels, hasLength(ScenarioPreset.all.length));
    });
  });
}
