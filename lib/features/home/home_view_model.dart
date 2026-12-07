import 'package:flutter/foundation.dart';

import '../../data/models/match_record.dart';
import '../../data/models/player.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/settings_repository.dart';

/// Loads everything the home screen shows from the database.
class HomeViewModel extends ChangeNotifier {
  final MatchRepository matches;
  final SettingsRepository settings;

  HomeViewModel(this.matches, this.settings);

  bool isLoading = true;
  Player? player; // null when nobody has signed in or chosen guest mode
  List<MatchRecord> recentMatches = [];
  bool dailyDone = false;
  int pendingUploads = 0;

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
  }
}
