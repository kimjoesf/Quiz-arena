/// Which ranking table to read: all-time (global) or this week's (weekly).
enum LeaderboardPeriod { global, weekly }

/// One player's row on a leaderboard.
class LeaderboardEntry {
  final String playerId;
  final String nickname;
  final int points;
  final int accuracy; // percent, 0 to 100
  final int gamesPlayed;

  const LeaderboardEntry({
    required this.playerId,
    required this.nickname,
    required this.points,
    required this.accuracy,
    required this.gamesPlayed,
  });
}

/// A leaderboard entry together with its position (1 = first place).
class RankedEntry {
  final int rank;
  final LeaderboardEntry entry;

  const RankedEntry({required this.rank, required this.entry});
}
