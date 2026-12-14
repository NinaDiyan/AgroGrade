import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier for managing application ThemeMode (Light vs Dark).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static ThemeMode currentMode = ThemeMode.light;
  static bool get isDark => currentMode == ThemeMode.dark;

  @override
  ThemeMode build() {
    currentMode = ThemeMode.light;
    return ThemeMode.light;
  }

  void setTheme(ThemeMode mode) {
    currentMode = mode;
    state = mode;
  }

  void toggleTheme() {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    currentMode = next;
    state = next;
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
