import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../core/services/reminder_service.dart';
import '../../data/models/category.dart';
import '../../data/models/match_record.dart';
import '../../data/models/player.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/daily_category.dart';

/// Loads everything the home screen shows from the database.
class HomeViewModel extends ChangeNotifier {
  final MatchRepository matches;
  final SettingsRepository settings;

  /// Moves the streak reminder after each load. Home is reloaded after every
  /// saved game, so a player who played today is not reminded today.
  final ReminderService? reminders;

  HomeViewModel(this.matches, this.settings, {this.reminders});

  bool isLoading = true;
  Player? player; // null when nobody has signed in or chosen guest mode
  List<MatchRecord> recentMatches = [];
  bool dailyDone = false;
  int pendingUploads = 0;

  /// Today's daily challenge category (no internet needed).
  Category get dailyCategory => DailyCategory.forDate(DateTime.now());

  /// Reads the current player's data. Call again after a game is saved.
  Future<void> load() async {
    final playerId = settings.currentPlayerId;
    if (playerId != null) {
      player = await matches.getPlayer(playerId);
      recentMatches = await matches.getRecentMatches(playerId);
      dailyDone = await matches.isDailyDoneToday(playerId);
      pendingUploads = await matches.countPendingScores();
    }
    isLoading = false;
    notifyListeners();
    await reminders?.refreshStreak();
  }
}
