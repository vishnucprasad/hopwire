import 'package:flutter/material.dart';
import 'package:hopwire/app/router/app_destination.dart';
import 'package:hopwire/core/widgets/app_header.dart';
import 'package:hopwire/core/widgets/app_sidebar.dart';
import 'package:hopwire/core/widgets/server_error_banner.dart';

/// Sidebar (248px) | Header (48px) over the fluid content workspace.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.destination,
    required this.child,
  });

  final AppDestination destination;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          AppSidebar(current: destination),
          Expanded(
            child: Column(
              children: [
                AppHeader(destination: destination),
                const ServerErrorBanner(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
