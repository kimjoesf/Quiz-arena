import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/settings/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('theme is "system" by default and is saved when changed', () async {
    SharedPreferences.setMockInitialValues({});
    final vm = SettingsViewModel(
      SettingsRepository(await SharedPreferences.getInstance()),
    );

    expect(vm.themeMode, ThemeMode.system);
    await vm.setThemeMode(ThemeMode.dark);

    // A new repository reads what was saved (like restarting the app).
    final again = SettingsRepository(await SharedPreferences.getInstance());
    expect(again.themeMode, ThemeMode.dark);
  });

  test('switches are off by default and remember their value', () async {
    SharedPreferences.setMockInitialValues({});
    final vm = SettingsViewModel(
      SettingsRepository(await SharedPreferences.getInstance()),
    );

    expect(vm.isOn(SettingKeys.dailyReminder), false);
    await vm.setSwitch(SettingKeys.dailyReminder, true);
    expect(vm.isOn(SettingKeys.dailyReminder), true);
  });

  test('signing out clears the saved session', () async {
    SharedPreferences.setMockInitialValues({
      'current_player_id': 'p1',
      'is_guest': true,
      'theme_mode': 'dark',
    });
    final repo = SettingsRepository(await SharedPreferences.getInstance());

    await repo.clearSession();

    expect(repo.currentPlayerId, isNull);
    expect(repo.isGuest, false);
    expect(repo.themeMode, ThemeMode.dark); // other settings are kept
  });
}
