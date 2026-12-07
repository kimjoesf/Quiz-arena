import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena_starter/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena_starter/data/repositories/match_repository.dart';
import 'package:quiz_arena_starter/data/repositories/settings_repository.dart';
import 'package:quiz_arena_starter/features/home/home_view_model.dart';
import 'package:quiz_arena_starter/features/profile/profile_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_db.dart';

void main() {
  late MatchRepository matches;
  late SettingsRepository settings;

  // A player with a 4-day streak and 6 games in 3 categories.
  setUp(() async {
    matches = MatchRepository(MatchLocalDataSource(await openTestDb()));
    SharedPreferences.setMockInitialValues({'current_player_id': 'p1'});
    settings = SettingsRepository(await SharedPreferences.getInstance());

    await matches.savePlayer(testPlayer(xp: 120, streak: 4));
    const categories = ['Science', 'History', 'Sports'];
    for (var i = 0; i < 6; i++) {
      await matches.saveMatch(
        testMatch('m$i', daysAgo: i, category: categories[i % 3]),
        [],
        testPlayer(xp: 120, streak: 4),
        isSignedIn: i == 0, // only one waiting upload
      );
    }
  });

  test('home shows the streak, 5 recent games and pending uploads', () async {
    final vm = HomeViewModel(matches, settings);
    await vm.load();

    expect(vm.player!.currentStreak, 4);
    expect(vm.recentMatches.length, 5);
    expect(vm.dailyDone, false);
    expect(vm.pendingUploads, 1);
  });

  test('profile loads stats and filters history by category', () async {
    final vm = ProfileViewModel(matches, settings);
    await vm.load();

    expect(vm.player!.xp, 120);
    expect(vm.stats!.gamesPlayed, 6);
    expect(vm.categories, ['History', 'Science', 'Sports']);

    await vm.filterBy('Science');
    expect(vm.history.length, 2);
    expect(vm.history.every((m) => m.category == 'Science'), true);
  });

  test('no player yet -> screens stay empty instead of crashing', () async {
    SharedPreferences.setMockInitialValues({});
    final empty = SettingsRepository(await SharedPreferences.getInstance());
    final vm = HomeViewModel(matches, empty);
    await vm.load();

    expect(vm.isLoading, false);
    expect(vm.player, isNull);
  });
}
