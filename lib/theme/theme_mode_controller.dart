import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeModeController extends ChangeNotifier {
  static const _preferenceKey = 'app_theme_mode';

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    _themeMode = preferences.getString(_preferenceKey) == ThemeMode.dark.name
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    if (themeMode != ThemeMode.light && themeMode != ThemeMode.dark) {
      throw ArgumentError.value(
        themeMode,
        'themeMode',
        'Must be light or dark.',
      );
    }
    if (themeMode == _themeMode) return;

    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_preferenceKey, themeMode.name);
    if (!saved) {
      throw StateError('Could not save the theme preference.');
    }

    _themeMode = themeMode;
    notifyListeners();
  }
}

class ThemeModeScope extends InheritedNotifier<ThemeModeController> {
  const ThemeModeScope({
    super.key,
    required ThemeModeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeModeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'ThemeModeScope is missing from this context.');
    return scope!.notifier!;
  }
}
