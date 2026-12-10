import 'package:flutter_test/flutter_test.dart';
import 'package:hopwire/features/endpoints/presentation/unsaved_changes_guard.dart';

void main() {
  test('one endpoint', () {
    expect(
      describeUnsavedChanges(endpoints: 1, scenarios: 0),
      '1 endpoint has unsaved changes. Save them before quitting?',
    );
  });

  test('several endpoints', () {
    expect(
      describeUnsavedChanges(endpoints: 3, scenarios: 0),
      '3 endpoints have unsaved changes. Save them before quitting?',
    );
  });

  test('one scenario', () {
    expect(
      describeUnsavedChanges(endpoints: 0, scenarios: 1),
      '1 scenario has unsaved changes. Save them before quitting?',
    );
  });

  test('endpoints and scenarios together use "have"', () {
    expect(
      describeUnsavedChanges(endpoints: 1, scenarios: 1),
      '1 endpoint and 1 scenario have unsaved changes. '
      'Save them before quitting?',
    );
    expect(
      describeUnsavedChanges(endpoints: 2, scenarios: 3),
      '2 endpoints and 3 scenarios have unsaved changes. '
      'Save them before quitting?',
    );
  });
}
