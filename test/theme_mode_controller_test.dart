import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:campus_assistant/theme/theme_mode_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads and persists the selected theme mode', () async {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
    final controller = ThemeModeController();
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.themeMode, ThemeMode.dark);

    await controller.setThemeMode(ThemeMode.light);
    expect(controller.themeMode, ThemeMode.light);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('app_theme_mode'), 'light');
  });
}
