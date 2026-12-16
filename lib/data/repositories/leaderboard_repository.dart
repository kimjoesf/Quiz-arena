import '../mock/competition_mock_data.dart';
import '../models/leaderboard_entry.dart';

/// Gives the leaderboard screens their rows.
/// Milestone 1 returns mock data. Milestone 2 reads the Firestore
/// global and weekly leaderboards here instead.
class LeaderboardRepository {
  Future<List<LeaderboardEntry>> fetch(LeaderboardPeriod period) async {
    return switch (period) {
      LeaderboardPeriod.global => MockCompetitionData.globalEntries,
      LeaderboardPeriod.weekly => MockCompetitionData.weeklyEntries,
    };
  }
}
