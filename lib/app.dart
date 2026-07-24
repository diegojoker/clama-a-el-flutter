import 'package:flutter/material.dart';
import 'core/navigation/app_navigator.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_mode.dart';
import 'core/theme/theme_controller.dart';
import 'features/onboarding/presentation/pages/app_gate.dart';

class ClamaAElApp extends StatelessWidget {
  const ClamaAElApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, mode, _) {
        // AppColors' neutral getters read ThemeController.instance.value
        // directly, so re-reading AppTheme.current here picks up the new
        // palette. A ValueKey on MaterialApp forces a full remount — const
        // screen widgets further down would otherwise be canonicalized and
        // never rebuild, leaving the old palette on screen.
        return MaterialApp(
          key: ValueKey(mode),
          navigatorKey: rootNavigatorKey,
          title: 'Clama a Él',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.current,
          home: const AppGate(),
        );
      },
    );
  }
}
