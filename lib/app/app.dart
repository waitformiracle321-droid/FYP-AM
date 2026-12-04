import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class TechRiveApp extends ConsumerWidget {
  const TechRiveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'TechRive Academic Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.corporateTrustLight,
      darkTheme: AppTheme.midnightBlueDark,
      themeMode: mode,
      routerConfig: router,
    );
  }
}
