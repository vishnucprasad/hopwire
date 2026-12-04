import 'package:go_router/go_router.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/core/widgets/app_shell.dart';
import 'package:hopwire/core/widgets/placeholder_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppDestination.overview.path,
    routes: [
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
                // Replace with the real screen as each feature lands.
                child: PlaceholderScreen(destination: d),
              ),
            ),
        ],
      ),
    ],
  );
}
