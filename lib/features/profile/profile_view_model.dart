import 'package:flutter/foundation.dart';

import '../../data/models/match_record.dart';
import '../../data/models/player.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/settings_repository.dart';

/// Loads the player's progress, totals and match history from the database.
class ProfileViewModel extends ChangeNotifier {
  final MatchRepository matches;
  final SettingsRepository settings;

  ProfileViewModel(this.matches, this.settings);

  bool isLoading = true;
  Player? player; // null when nobody has signed in or chosen guest mode
  ProfileStats? stats;
  List<String> categories = [];
  List<MatchRecord> history = [];
  String? selectedCategory; // null means "All"

  /// Reads everything the profile screen needs.
  Future<void> load() async {
    final playerId = settings.currentPlayerId;
    if (playerId != null) {
      player = await matches.getPlayer(playerId);
      stats = await matches.getStats(playerId);
      categories = await matches.getCategories(playerId);
      history = await matches.getMatches(playerId, category: selectedCategory);
    }
    isLoading = false;
    notifyListeners();
  }

  /// Shows only one category's matches (or all when null).
  Future<void> filterBy(String? category) async {
    selectedCategory = category;
    await load();
  }

  /// The scores of the last 10 games, oldest first (for the chart).
  List<int> get lastScores =>
      history.take(10).map((m) => m.score).toList().reversed.toList();
}
