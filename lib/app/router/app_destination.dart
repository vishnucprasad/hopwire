import 'package:flutter/material.dart';

/// Every top-level screen in the shell. Drives the sidebar, the header
/// breadcrumb and the router, so adding a screen is a one-line change.
enum AppDestination {
  overview(
    label: 'Overview',
    path: '/overview',
    icon: Icons.space_dashboard_outlined,
    description: 'Workspace summary, server status and recent activity.',
  ),
  endpoints(
    label: 'Endpoints',
    path: '/endpoints',
    icon: Icons.alt_route,
    description: 'Create and configure mock REST endpoints.',
  ),
  scenarios(
    label: 'Scenarios',
    path: '/scenarios',
    icon: Icons.layers_outlined,
    description: 'Alternative responses for each endpoint.',
  ),
  runner(
    label: 'Request Runner',
    path: '/runner',
    icon: Icons.send_outlined,
    description: 'Send requests and inspect responses.',
  ),
  history(
    label: 'Request History',
    path: '/history',
    icon: Icons.history,
    description: 'Every request the local server has received.',
  ),
  server(
    label: 'Server',
    path: '/server',
    icon: Icons.dns_outlined,
    description: 'Start, stop and monitor the local mock server.',
  ),
  settings(
    label: 'Settings',
    path: '/settings',
    icon: Icons.settings_outlined,
    description: 'Appearance, server defaults and editor preferences.',
  );

  const AppDestination({
    required this.label,
    required this.path,
    required this.icon,
    required this.description,
  });

  final String label;
  final String path;
  final IconData icon;
  final String description;

  /// Settings is pinned to the bottom of the sidebar.
  bool get isPinnedBottom => this == AppDestination.settings;

  /// Matches nested routes too (e.g. `/endpoints/123` → endpoints).
  static AppDestination fromLocation(String location) {
    return AppDestination.values.firstWhere(
      (d) => location == d.path || location.startsWith('${d.path}/'),
      orElse: () => AppDestination.overview,
    );
  }
}
