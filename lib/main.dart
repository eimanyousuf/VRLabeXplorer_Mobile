import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'firebase_options.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  // Required before using Firebase or other plugins
  // before runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // DEBUG: Check whether Firebase initialization starts.
  debugPrint('STEP 1: Starting Firebase');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // DEBUG: If this appears, Firebase initialized successfully.
  debugPrint('STEP 2: Firebase finished');

  // Load saved theme (Light / Dark / System)
  await ThemeController.initialize();

  // DEBUG: If this appears, theme initialization completed.
  debugPrint('STEP 3: Theme finished');

  // Start the Flutter application.
  runApp(const VRLabExplorerApp());

  // DEBUG: If this appears, runApp() was reached.
  debugPrint('STEP 4: App started');
}

class VRLabExplorerApp extends StatelessWidget {
  const VRLabExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.themeMode,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'VR LabeXplorer',

          // Removes the DEBUG banner.
          debugShowCheckedModeBanner: false,

          // Light theme
          theme: AppTheme.lightTheme,

          // Dark theme
          darkTheme: AppTheme.darkTheme,

          // Current selected theme
          themeMode: themeMode,

          // First screen of the application
          home: const SplashScreen(),
        );
      },
    );
  }
}