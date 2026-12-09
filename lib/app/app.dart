import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hopwire/app/config/app_config.dart';
import 'package:hopwire/app/router/app_router.dart';
import 'package:hopwire/app/theme/app_theme.dart';
import 'package:hopwire/features/endpoints/presentation/unsaved_changes_guard.dart';
import 'package:hopwire/shared/providers/theme_mode_provider.dart';

class HopwireApp extends ConsumerWidget {
  const HopwireApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeControllerProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) =>
          UnsavedChangesGuard(child: child ?? const SizedBox.shrink()),
    );
  }
}
