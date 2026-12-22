import '../datasources/match_local_data_source.dart';
import '../models/match_record.dart';
import '../models/player.dart';

/// What the view-models use to read and save matches.
/// The view-models don't know the data comes from SQLite.
class MatchRepository {
  final MatchLocalDataSource local;

  MatchRepository(this.local);

  Future<Player?> getPlayer(String id) => local.getPlayer(id);

  Future<void> savePlayer(Player player) => local.savePlayer(player);

  Future<List<MatchRecord>> getRecentMatches(String playerId) =>
      local.getMatches(playerId, limit: 5);

  Future<List<MatchRecord>> getMatches(String playerId, {String? category}) =>
      local.getMatches(playerId, category: category);

  Future<List<MatchAnswer>> getAnswers(String matchId) =>
      local.getAnswers(matchId);

  Future<ProfileStats> getStats(String playerId) => local.getStats(playerId);

  Future<List<String>> getCategories(String playerId) =>
      local.getCategories(playerId);

  Future<bool> isDailyDoneToday(String playerId) =>
      local.isDailyDoneToday(playerId);

  Future<int> countPendingScores() => local.countPendingScores();

  Future<List<MatchRecord>> getPendingMatches() => local.getPendingMatches();

  Future<void> markScoreUploaded(String matchId) =>
      local.markScoreUploaded(matchId);

  Future<void> recordUploadAttempt(String matchId) =>
      local.recordUploadAttempt(matchId);

  // Upload queue, used by SyncService.
  Future<List<PendingScore>> getPendingScores(String playerId) =>
      local.getPendingScores(playerId);
  Future<void> markUploading(int id) => local.markUploading(id);
  Future<void> deletePendingScore(int id) => local.deletePendingScore(id);
  Future<void> recordUploadFailure(int id, String error, int maxAttempts) =>
      local.recordUploadFailure(id, error, maxAttempts);
  Future<void> resetStuckUploads() => local.resetStuckUploads();

  /// Saves a finished game together with the player's new progress
  /// (xp, level, streaks), which the caller has already calculated.
  /// Only signed-in players get an upload-queue row (guests upload nothing).
  Future<void> saveMatch(
    MatchRecord match,
    List<MatchAnswer> answers,
    Player updatedPlayer, {
    required bool isSignedIn,
  }) =>
      local.insertMatch(match, answers, updatedPlayer, queueUpload: isSignedIn);
}
