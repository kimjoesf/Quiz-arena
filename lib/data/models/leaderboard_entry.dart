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

  /// A Firestore document in leaderboards/{period}/entries/{playerId}.
  factory LeaderboardEntry.fromJson(String id, Map<String, dynamic> json) =>
      LeaderboardEntry(
        playerId: id,
        nickname: json['nickname'] as String? ?? '',
        points: (json['score'] as num?)?.toInt() ?? 0,
        accuracy: (json['accuracy'] as num?)?.toInt() ?? 0,
        gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
      );
}

/// A leaderboard entry together with its position (1 = first place).
class RankedEntry {
  final int rank;
  final LeaderboardEntry entry;

  const RankedEntry({required this.rank, required this.entry});
}
