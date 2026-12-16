import 'package:material_ui/material_ui.dart';

import '../main.dart';

/// Manages the application's [ThemeMode] (system, light, or dark).
class ThemeManager extends ChangeNotifier {
  static const _themeKey = 'themeMode';

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> init() async {
    final value = userPrefsBox.get(_themeKey) ?? 'system';

    _themeMode = switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;

    _themeMode = mode;

    await userPrefsBox.put(_themeKey, mode.name);

    notifyListeners();
  }
}
