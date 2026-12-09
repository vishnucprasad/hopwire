import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/core/widgets/app_shell.dart';
import 'package:hopwire/core/widgets/placeholder_screen.dart';
import 'package:hopwire/features/dev/component_gallery_screen.dart';
import 'package:hopwire/features/endpoints/presentation/endpoints_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppDestination.overview.path,
    routes: [
      // Debug-only component playground (remove once screens use the components).
      if (kDebugMode)
        GoRoute(
          path: '/gallery',
          builder: (context, state) => const ComponentGalleryScreen(),
        ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          destination: AppDestination.fromLocation(state.matchedLocation),
          child: child,
        ),
        routes: [
          for (final d in AppDestination.values)
            GoRoute(
              path: d.path,
              name: d.name,
              // Desktop navigation: no slide transitions between sections.
              pageBuilder: (context, state) => NoTransitionPage(
                key: state.pageKey,
                // Swap placeholders for real screens as each feature lands.
                child: switch (d) {
                  AppDestination.endpoints => const EndpointsScreen(),
                  _ => PlaceholderScreen(destination: d),
                },
              ),
            ),
        ],
      ),
    ],
  );
}
