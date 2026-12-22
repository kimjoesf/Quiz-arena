import 'package:flutter/material.dart';

import '../../core/services/reminder_service.dart';
import '../../data/repositories/settings_repository.dart';

/// Holds the settings shown on the settings screen, including the theme.
/// It lives above MaterialApp so changing the theme redraws the whole app.
class SettingsViewModel extends ChangeNotifier {
  final SettingsRepository repository;

  final ReminderService? reminders;

  SettingsViewModel(this.repository, {this.reminders});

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

  /// Turns the daily or streak reminder on or off. Returns false when
  /// notification permission was refused (the switch then stays off).
  Future<bool> setReminder(String key, bool on) async {
    var ok = true;
    if (reminders == null) {
      await repository.setSwitch(key, on);
    } else {
      ok = await reminders!.setEnabled(key, on);
    }
    notifyListeners();
    return ok;
  }
}
