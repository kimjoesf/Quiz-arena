import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves small user preferences on the phone (SharedPreferences).
class SettingsRepository {
  final SharedPreferences prefs;

  SettingsRepository(this.prefs);

  /// Light, dark or system theme. Saved as its name, e.g. "dark".
  ThemeMode get themeMode =>
      ThemeMode.values.byName(prefs.getString('theme_mode') ?? 'system');
  Future<void> setThemeMode(ThemeMode mode) =>
      prefs.setString('theme_mode', mode.name);

  /// The id of the player using the app (null before login or guest mode).
  String? get currentPlayerId => prefs.getString('current_player_id');
  Future<void> setCurrentPlayerId(String id) =>
      prefs.setString('current_player_id', id);

  /// True when the player chose guest mode (no account, nothing uploaded).
  bool get isGuest => prefs.getBool('is_guest') ?? false;
  Future<void> setGuest(bool value) => prefs.setBool('is_guest', value);

  /// Forgets who was signed in (on sign-out). Game history is kept.
  Future<void> clearSession() async {
    await prefs.remove('current_player_id');
    await prefs.remove('is_guest');
  }

  /// The on/off switches. Each one is false until the user turns it on.
  bool getSwitch(String key) => prefs.getBool(key) ?? false;
  Future<void> setSwitch(String key, bool value) => prefs.setBool(key, value);
}

/// The names of the on/off settings, so we never mistype them.
class SettingKeys {
  static const readQuestionsAloud = 'read_questions_aloud';
  static const voiceAnswers = 'voice_answers';
  static const dailyReminder = 'daily_reminder';
  static const challengeAlerts = 'challenge_alerts';
  static const streakReminder = 'streak_reminder';
}
