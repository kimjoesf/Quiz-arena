// A player's profile (row of `players`, mirrored in Firestore `players/{uid}`).
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.nickname,
    required this.email,
    required this.createdAt,
    this.xp = 0,
    this.level = 1,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastPlayedOn,
    this.role = 'player',
  });

  final String id;
  final String nickname;
  final String email;
  final DateTime createdAt;
  final int xp;
  final int level;
  final int currentStreak;
  final int longestStreak;
  final String? lastPlayedOn;
  final String role;

  static const guestId = 'guest';
  bool get isGuest => id == guestId;

  // Creates a new instance with updated fields, it is just a simple update method
  PlayerProfile copyWith({
    String? nickname,
    int? xp,
    int? level,
    int? currentStreak,
    int? longestStreak,
    String? lastPlayedOn,
  }) => PlayerProfile(
    id: id,
    nickname: nickname ?? this.nickname,
    email: email,
    createdAt: createdAt,
    xp: xp ?? this.xp,
    level: level ?? this.level,
    currentStreak: currentStreak ?? this.currentStreak,
    longestStreak: longestStreak ?? this.longestStreak,
    lastPlayedOn: lastPlayedOn ?? this.lastPlayedOn,
    role: role,
  );

  factory PlayerProfile.guest() => PlayerProfile(
    id: guestId,
    nickname: 'Guest',
    email: '',
    createdAt: DateTime.now(),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'nickname': nickname,
    'email': email,
    'xp': xp,
    'level': level,
    'current_streak': currentStreak,
    'longest_streak': longestStreak,
    'last_played_on': lastPlayedOn,
    'created_at': createdAt.toIso8601String(),
    'role': role,
  };

  factory PlayerProfile.fromMap(Map<String, dynamic> m) => PlayerProfile(
    id: m['id'] as String,
    nickname: m['nickname'] as String,
    email: m['email'] as String,
    xp: m['xp'] as int,
    level: m['level'] as int,
    currentStreak: m['current_streak'] as int,
    longestStreak: m['longest_streak'] as int,
    lastPlayedOn: m['last_played_on'] as String?,
    createdAt: DateTime.parse(m['created_at'] as String),
    role: m['role'] as String,
  );

  Map<String, dynamic> toJson() => {
    'nickname': nickname,
    'email': email,
    'xp': xp,
    'level': level,
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'createdAt': createdAt.toIso8601String(),
    'role': role,
  };

  factory PlayerProfile.fromJson(String id, Map<String, dynamic> j) =>
      PlayerProfile(
        id: id,
        nickname: j['nickname'] as String,
        email: (j['email'] as String?) ?? '',
        xp: (j['xp'] as int?) ?? 0,
        level: (j['level'] as int?) ?? 1,
        currentStreak: (j['currentStreak'] as int?) ?? 0,
        longestStreak: (j['longestStreak'] as int?) ?? 0,
        createdAt:
            DateTime.tryParse((j['createdAt'] as String?) ?? '') ??
            DateTime.now(),
        role: (j['role'] as String?) ?? 'player',
      );
}
