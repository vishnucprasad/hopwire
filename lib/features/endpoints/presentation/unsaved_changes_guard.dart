import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/app/router/app_router.dart';
import 'package:hopwire/features/endpoints/presentation/dirty_endpoints_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_editor_provider.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_list_providers.dart';
import 'package:hopwire/features/endpoints/presentation/endpoint_providers.dart';

enum UnsavedChoice { cancel, discard, saveAll }

/// Asks before the app quits while endpoints have unsaved edits.
///
/// Edits are not lost when you switch endpoints, sections or workspaces
/// (drafts stay in memory), so quitting is the one moment they could vanish.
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
    final dirty = ref.read(dirtyEndpointsProvider);
    if (dirty.isEmpty) return AppExitResponse.exit;

    // Ignore flags left behind by endpoints that no longer exist (for
    // example, deleted together with their workspace).
    final repo = ref.read(endpointRepositoryProvider);
    final live = <int>[];
    for (final id in dirty) {
      if (await repo.getById(id) != null) {
        live.add(id);
      } else {
        ref.read(dirtyEndpointsProvider.notifier).mark(id, dirty: false);
      }
    }
    if (live.isEmpty) return AppExitResponse.exit;

    final router = ref.read(appRouterProvider);
    final navContext = router.routerDelegate.navigatorKey.currentContext;
    // Can't ask, so don't trap the user in an app that won't close.
    if (navContext == null || !navContext.mounted) return AppExitResponse.exit;

    final choice = await showUnsavedChangesDialog(
      navContext,
      count: live.length,
    );
    switch (choice) {
      case UnsavedChoice.cancel:
        return AppExitResponse.cancel;
      case UnsavedChoice.discard:
        return AppExitResponse.exit;
      case UnsavedChoice.saveAll:
        for (final id in live) {
          await ref.read(endpointEditorProvider(id).notifier).save();
        }
        final stillDirty = live
            .where((id) => ref.read(dirtyEndpointsProvider).contains(id))
            .toList();
        if (stillDirty.isEmpty) return AppExitResponse.exit;

        // Some edits can't be saved (invalid path, duplicate route...).
        // Stay open and show the first one so the user can fix it.
        ref.read(selectedEndpointProvider.notifier).select(stillDirty.first);
        router.go(AppDestination.endpoints.path);
        return AppExitResponse.cancel;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<UnsavedChoice> showUnsavedChangesDialog(
  BuildContext context, {
  required int count,
}) async {
  final cs = Theme.of(context).colorScheme;
  final noun = count == 1 ? 'endpoint has' : 'endpoints have';

  final result = await showDialog<UnsavedChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text('Unsaved changes'),
      content: SizedBox(
        width: 380,
        child: Text('$count $noun unsaved changes. Save them before quitting?'),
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
