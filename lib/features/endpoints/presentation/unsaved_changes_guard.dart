import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/router/app_router.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_tab_provider.dart';
import 'package:hopwire/features/scenarios/presentation/dirty_scenarios_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_editor_provider.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_list_providers.dart';
import 'package:hopwire/features/scenarios/presentation/scenario_providers.dart';

enum UnsavedChoice { cancel, discard, saveAll }

/// "2 endpoints and 1 scenario have unsaved changes. Save them before
/// quitting?" Pure, so it can be tested.
String describeUnsavedChanges({required int endpoints, required int scenarios}) {
  final parts = [
    if (endpoints > 0) '$endpoints ${endpoints == 1 ? 'endpoint' : 'endpoints'}',
    if (scenarios > 0) '$scenarios ${scenarios == 1 ? 'scenario' : 'scenarios'}',
  ];
  final verb = endpoints + scenarios == 1 ? 'has' : 'have';
  return '${parts.join(' and ')} $verb unsaved changes. '
      'Save them before quitting?';
}

/// Asks before the app quits while endpoints or scenarios have unsaved
/// edits.
///
/// Edits are not lost when you switch endpoints, tabs, sections or
/// workspaces (drafts stay in memory), so quitting is the one moment they
/// could vanish.
class UnsavedChangesGuard extends ConsumerStatefulWidget {
  const UnsavedChangesGuard({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UnsavedChangesGuard> createState() =>
      _UnsavedChangesGuardState();
}

class _UnsavedChangesGuardState extends ConsumerState<UnsavedChangesGuard> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _onExitRequested() async {
    final dirtyEndpoints = ref.read(dirtyEndpointsProvider);
    final dirtyScenarios = ref.read(dirtyScenariosProvider);
    if (dirtyEndpoints.isEmpty && dirtyScenarios.isEmpty) {
      return AppExitResponse.exit;
    }

    // Ignore flags left behind by items that no longer exist (for example,
    // deleted together with their workspace or endpoint).
    final endpointRepo = ref.read(endpointRepositoryProvider);
    final scenarioRepo = ref.read(scenarioRepositoryProvider);
    final liveEndpoints = <int>[];
    final liveScenarios = <int>[];
    for (final id in dirtyEndpoints) {
      if (await endpointRepo.getById(id) != null) {
        liveEndpoints.add(id);
      } else {
        ref.read(dirtyEndpointsProvider.notifier).mark(id, dirty: false);
      }
    }
    for (final id in dirtyScenarios) {
      if (await scenarioRepo.getById(id) != null) {
        liveScenarios.add(id);
      } else {
        ref.read(dirtyScenariosProvider.notifier).mark(id, dirty: false);
      }
    }
    if (liveEndpoints.isEmpty && liveScenarios.isEmpty) {
      return AppExitResponse.exit;
    }

    final router = ref.read(appRouterProvider);
    final navContext = router.routerDelegate.navigatorKey.currentContext;
    // Can't ask, so don't trap the user in an app that won't close.
    if (navContext == null || !navContext.mounted) return AppExitResponse.exit;

    final choice = await showUnsavedChangesDialog(
      navContext,
      endpoints: liveEndpoints.length,
      scenarios: liveScenarios.length,
    );
    switch (choice) {
      case UnsavedChoice.cancel:
        return AppExitResponse.cancel;
      case UnsavedChoice.discard:
        return AppExitResponse.exit;
      case UnsavedChoice.saveAll:
        for (final id in liveEndpoints) {
          await ref.read(endpointEditorProvider(id).notifier).save();
        }
        for (final id in liveScenarios) {
          await ref.read(scenarioEditorProvider(id).notifier).save();
        }

        final stillEndpoints = liveEndpoints
            .where((id) => ref.read(dirtyEndpointsProvider).contains(id))
            .toList();
        final stillScenarios = liveScenarios
            .where((id) => ref.read(dirtyScenariosProvider).contains(id))
            .toList();
        if (stillEndpoints.isEmpty && stillScenarios.isEmpty) {
          return AppExitResponse.exit;
        }

        // Some edits can't be saved (invalid path, duplicate name...). Stay
        // open and show the first one so the user can fix it.
        if (stillEndpoints.isNotEmpty) {
          ref.read(selectedEndpointProvider.notifier).select(stillEndpoints.first);
          ref.read(endpointEditorTabProvider.notifier).select(kResponseTabIndex);
        } else {
          final scenario = await scenarioRepo.getById(stillScenarios.first);
          if (scenario != null) {
            ref.read(selectedEndpointProvider.notifier).select(scenario.endpointId);
            ref
                .read(selectedScenarioProvider(scenario.endpointId).notifier)
                .select(scenario.id);
            ref
                .read(endpointEditorTabProvider.notifier)
                .select(kScenariosTabIndex);
          }
        }
        router.go(AppDestination.endpoints.path);
        return AppExitResponse.cancel;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<UnsavedChoice> showUnsavedChangesDialog(
  BuildContext context, {
  required int endpoints,
  required int scenarios,
}) async {
  final cs = Theme.of(context).colorScheme;

  final result = await showDialog<UnsavedChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text('Unsaved changes'),
      content: SizedBox(
        width: 380,
        child: Text(
          describeUnsavedChanges(endpoints: endpoints, scenarios: scenarios),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(UnsavedChoice.cancel),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: cs.error),
          onPressed: () => Navigator.of(context).pop(UnsavedChoice.discard),
          child: const Text('Discard and Quit'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(UnsavedChoice.saveAll),
          child: const Text('Save All and Quit'),
        ),
      ],
    ),
  );
  return result ?? UnsavedChoice.cancel;
}
