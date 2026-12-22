import '../../data/repositories/match_repository.dart';
import '../../data/repositories/settings_repository.dart';
import 'notification_service.dart';

/// The daily and streak reminders that the Settings switches turn on and off.
class ReminderService {
  ReminderService(
    this.notifications,
    this.settings,
    this.matches, {
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final NotificationService notifications;
  final SettingsRepository settings;
  final MatchRepository matches;
  final DateTime Function() _now;

  // Fixed ids: scheduling again replaces the old one, never a duplicate.
  static const dailyId = 5001;
  static const streakId = 5002;
  static const dailyHour = 18; // 6 pm
  static const streakHour = 20; // 8 pm

  /// When a reminder at [hour] should first appear: today if that time is
  /// still ahead (and [skipToday] is false), otherwise tomorrow.
  static DateTime nextAt(DateTime now, int hour, {bool skipToday = false}) {
    final today = DateTime(now.year, now.month, now.day, hour);
    if (!skipToday && today.isAfter(now)) return today;
    return DateTime(now.year, now.month, now.day + 1, hour);
  }

  /// Turns one reminder on or off. Turning on asks for permission first;
  /// if it is refused the switch stays off and this returns false.
  Future<bool> setEnabled(String key, bool on) async {
    if (on && !await notifications.requestPermission()) {
      await settings.setSwitch(key, false);
      return false;
    }
    await settings.setSwitch(key, on);
    await _apply(key);
    return true;
  }

  /// On app start: schedules again the reminders that are switched on.
  Future<void> restore() async {
    await _apply(SettingKeys.dailyReminder);
    await _apply(SettingKeys.streakReminder);
  }

  /// After a game: if the player played today, the next streak reminder is
  /// tomorrow.
  Future<void> refreshStreak() => _apply(SettingKeys.streakReminder);

  Future<void> _apply(String key) async {
    await notifications.ready;
    final daily = key == SettingKeys.dailyReminder;
    final id = daily ? dailyId : streakId;
    if (!settings.getSwitch(key)) return notifications.cancel(id);

    final now = _now();
    await notifications.scheduleDaily(
      id: id,
      title: 'Quiz Arena',
      body: daily
          ? 'Your daily challenge is ready'
          : 'Play today to keep your streak',
      first: daily
          ? nextAt(now, dailyHour)
          : nextAt(now, streakHour, skipToday: await _playedToday(now)),
    );
  }

  Future<bool> _playedToday(DateTime now) async {
    final id = settings.currentPlayerId;
    final last = id == null
        ? null
        : (await matches.getPlayer(id))?.lastPlayedDate?.toLocal();
    return last != null &&
        last.year == now.year &&
        last.month == now.month &&
        last.day == now.day;
  }
}
