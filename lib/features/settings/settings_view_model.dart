import 'package:flutter/material.dart';

import '../../data/repositories/settings_repository.dart';

/// Holds the settings shown on the settings screen, including the theme.
/// It lives above MaterialApp so changing the theme redraws the whole app.
class SettingsViewModel extends ChangeNotifier {
  final SettingsRepository repository;

  SettingsViewModel(this.repository);

  ThemeMode get themeMode => repository.themeMode;

  /// Saves the new theme and tells the app to redraw.
  Future<void> setThemeMode(ThemeMode mode) async {
    await repository.setThemeMode(mode);
    notifyListeners();
  }

  bool isOn(String key) => repository.getSwitch(key);

  /// Saves one on/off setting.
  /// (Member 4's notifications read these values to decide what to send.)
  Future<void> setSwitch(String key, bool value) async {
    await repository.setSwitch(key, value);
    notifyListeners();
  }
}
