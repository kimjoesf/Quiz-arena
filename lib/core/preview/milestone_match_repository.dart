import '../../data/datasources/match_local_data_source.dart';
import '../../data/models/match_record.dart';
import '../../data/models/player.dart';
import '../../data/repositories/match_repository.dart';

// Read-only sample data for the existing Home/Profile view-model interfaces.
// No SQLite database is opened and no scores are queued or uploaded in MS1.
class MilestoneMatchRepository implements MatchRepository {
  static const player = Player(
    id: 'milestone-preview',
    nickname: 'Quiz Player',
    xp: 120,
    level: 2,
    currentStreak: 3,
    longestStreak: 5,
    lastPlayedDate: null,
  );
  final _matches = [
    MatchRecord(
      id: 'sample-1',
      playerId: player.id,
      mode: 'solo',
      category: 'Science',
      difficulty: 'medium',
      score: 600,
      correctCount: 3,
      questionCount: 5,
      durationSeconds: 45,
      playedAt: DateTime(2026, 12, 8),
    ),
    MatchRecord(
      id: 'sample-2',
      playerId: player.id,
      mode: 'solo',
      category: 'History',
      difficulty: 'easy',
      score: 400,
      correctCount: 2,
      questionCount: 5,
      durationSeconds: 50,
      playedAt: DateTime(2026, 12, 7),
    ),
  ];
  @override
  MatchLocalDataSource get local =>
      throw UnsupportedError('MS1 uses sample data');
  @override
  Future<Player?> getPlayer(String id) async => player;
  @override
  Future<List<MatchRecord>> getRecentMatches(String playerId) async =>
      List.unmodifiable(_matches);
  @override
  Future<List<MatchRecord>> getMatches(
    String playerId, {
    String? category,
  }) async => _matches
      .where((m) => category == null || m.category == category)
      .toList();
  @override
  Future<List<MatchAnswer>> getAnswers(String matchId) async => [];
  @override
  Future<ProfileStats> getStats(String playerId) async => const ProfileStats(
    gamesPlayed: 2,
    accuracy: 50,
    bestScore: 600,
    favoriteCategory: 'Science',
  );
  @override
  Future<List<String>> getCategories(String playerId) async => [
    'History',
    'Science',
  ];
  @override
  Future<bool> isDailyDoneToday(String playerId) async => false;
  @override
  Future<int> countPendingScores() async => 0;
  @override
  Future<void> savePlayer(Player player) async =>
      throw UnsupportedError('MS1 sample data is read only');
  @override
  Future<void> saveMatch(
    MatchRecord match,
    List<MatchAnswer> answers,
    Player updatedPlayer, {
    required bool isSignedIn,
  }) async => throw UnsupportedError('MS1 does not save games');
}
