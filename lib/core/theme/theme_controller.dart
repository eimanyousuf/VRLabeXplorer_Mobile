import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController {
  ThemeController._();

  static const String _themeKey = 'app_theme_mode';

  static final ValueNotifier<ThemeMode> themeMode =
  ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> initialize() async {
    final preferences =
    await SharedPreferences.getInstance();

    final savedMode = preferences.getString(
      _themeKey,
    );

    switch (savedMode) {
      case 'light':
        themeMode.value = ThemeMode.light;
        break;

      case 'dark':
        themeMode.value = ThemeMode.dark;
        break;

      default:
        themeMode.value = ThemeMode.system;
    }
  }

  static Future<void> setThemeMode(
      ThemeMode mode,
      ) async {
    themeMode.value = mode;

    final preferences =
    await SharedPreferences.getInstance();

    await preferences.setString(
      _themeKey,
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }
}