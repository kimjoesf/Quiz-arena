/// The local player and their progress, as stored in the players table.
/// Member 1 owns the player identity (player_profile.dart): merge the two
/// files when Member 1 pushes theirs.
class Player {
  final String id;
  final String nickname;
  final int xp;
  final int level;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastPlayedDate;

  const Player({
    required this.id,
    required this.nickname,
    required this.xp,
    required this.level,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastPlayedDate,
  });

  /// Builds a Player from a row of the players table.
  factory Player.fromMap(Map<String, Object?> map) => Player(
    id: map['id'] as String,
    nickname: map['nickname'] as String,
    xp: map['xp'] as int,
    level: map['level'] as int,
    currentStreak: map['current_streak'] as int,
    longestStreak: map['longest_streak'] as int,
    lastPlayedDate: map['last_played_date'] == null
        ? null
        : DateTime.parse(map['last_played_date'] as String),
  );

  /// Turns this player into a row for the players table.
  Map<String, Object?> toMap() => {
    'id': id,
    'nickname': nickname,
    'xp': xp,
    'level': level,
    'current_streak': currentStreak,
    'longest_streak': longestStreak,
    'last_played_date': lastPlayedDate?.toIso8601String(),
  };
}
