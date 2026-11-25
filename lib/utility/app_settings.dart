import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeStorageKey = 'mindplan.theme_mode.v1';

/// Pengaturan global kecil yang perlu tetap berlaku setelah aplikasi dibuka ulang.
class AppSettings {
  AppSettings._();

  static final themeMode = ValueNotifier(ThemeMode.system);

  static Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_themeStorageKey);
    themeMode.value = switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeStorageKey, mode.name);
  }
}
