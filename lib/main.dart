import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'firebase_options.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load saved theme (Light / Dark / System)
  await ThemeController.initialize();

  runApp(const VRLabExplorerApp());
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
          debugShowCheckedModeBanner: false,

          theme: AppTheme.lightTheme,

          // Add this after we create darkTheme
          darkTheme: AppTheme.darkTheme,

          themeMode: themeMode,

          home: const SplashScreen(),
        );
      },
    );
  }
}