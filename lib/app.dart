import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/settings_provider.dart';
import 'screens/main_navigation_screen.dart';

class PriorixApp extends StatelessWidget {
  const PriorixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, _) {
        final accentColor = settingsProvider.accentColor;
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(accentColor),
          darkTheme: AppTheme.darkTheme(accentColor),
          themeMode: settingsProvider.flutterThemeMode,
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}