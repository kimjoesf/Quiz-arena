import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/reminder_service.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/domain/daily_category.dart';
import 'package:quiz_arena/features/home/home_screen.dart';
import 'package:quiz_arena/features/home/home_view_model.dart';
import 'package:quiz_arena/features/settings/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_db.dart';

/// Records what would be scheduled instead of talking to Android.
class FakeNotifications implements NotificationService {
  bool allow = true;
  final scheduled = <int, DateTime>{};
  final cancelled = <int>[];

  @override
  Future<void> get ready async {}

  @override
  Future<bool> requestPermission() async => allow;

  @override
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required DateTime first,
  }) async => scheduled[id] = first;

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // Tuesday 22 Dec 2026, 10:00: both reminder times are still ahead today.
  final now = DateTime(2026, 12, 22, 10);
  late FakeNotifications notifications;
  late SettingsRepository settings;
  late MatchRepository matches;
  late ReminderService reminders;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'current_player_id': 'p1'});
    settings = SettingsRepository(await SharedPreferences.getInstance());
    matches = MatchRepository(MatchLocalDataSource(await openTestDb()));
    await matches.savePlayer(testPlayer());
    notifications = FakeNotifications();
    reminders = ReminderService(
      notifications,
      settings,
      matches,
      clock: () => now,
    );
  });

  group('reminder switches', () {
    test('switching on schedules the reminder at 18:00', () async {
      expect(await reminders.setEnabled(SettingKeys.dailyReminder, true), true);

      expect(settings.getSwitch(SettingKeys.dailyReminder), true);
      expect(
        notifications.scheduled[ReminderService.dailyId],
        DateTime(2026, 12, 22, 18),
      );
    });

    test('switching off cancels the reminder', () async {
      await reminders.setEnabled(SettingKeys.dailyReminder, true);
      await reminders.setEnabled(SettingKeys.dailyReminder, false);

      expect(settings.getSwitch(SettingKeys.dailyReminder), false);
      expect(notifications.cancelled, [ReminderService.dailyId]);
    });

    test('refused permission turns the switch back off', () async {
      notifications.allow = false;
      final vm = SettingsViewModel(settings, reminders: reminders);

      expect(await vm.setReminder(SettingKeys.streakReminder, true), false);
      expect(vm.isOn(SettingKeys.streakReminder), false);
      expect(notifications.scheduled, isEmpty);
    });

    test('app start schedules again only the switches that are on', () async {
      await settings.setSwitch(SettingKeys.dailyReminder, true);

      await reminders.restore();

      expect(notifications.scheduled.keys, [ReminderService.dailyId]);
      expect(notifications.cancelled, [ReminderService.streakId]);
    });
  });

  test('streak reminder moves to tomorrow after playing today', () async {
    await reminders.setEnabled(SettingKeys.streakReminder, true);
    expect(
      notifications.scheduled[ReminderService.streakId],
      DateTime(2026, 12, 22, 20),
    );

    // A game saved this morning (saveMatch stores the new lastPlayedDate).
    final played = Player(
      id: 'p1',
      nickname: 'Tester',
      xp: 50,
      level: 1,
      currentStreak: 1,
      longestStreak: 1,
      lastPlayedDate: DateTime(2026, 12, 22, 9),
    );
    await matches.saveMatch(testMatch('m1'), [], played, isSignedIn: false);
    await reminders.refreshStreak();

    expect(
      notifications.scheduled[ReminderService.streakId],
      DateTime(2026, 12, 23, 20),
    );
  });

  group('daily category', () {
    test('the same date always gives the same category', () {
      expect(
        DailyCategory.forDate(DateTime(2026, 12, 22, 0, 5)).id,
        DailyCategory.forDate(DateTime(2026, 12, 22, 23, 55)).id,
      );
    });

    test('the next day gives a different category', () {
      expect(
        DailyCategory.forDate(DateTime(2026, 12, 23)).id,
        isNot(DailyCategory.forDate(DateTime(2026, 12, 22)).id),
      );
    });

    testWidgets("Home shows today's category", (tester) async {
      final vm = HomeViewModel(matches, settings);
      await tester.runAsync(vm.load);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: vm,
          child: const MaterialApp(home: HomeScreen()),
        ),
      );

      final today = DailyCategory.forDate(DateTime.now()).name;
      expect(find.textContaining(today), findsOneWidget);
    });
  });
}
