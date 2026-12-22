import '../../core/utils/cloud_guard.dart';
import '../../domain/progression.dart';
import '../datasources/cloud_data_source.dart';
import '../mock/competition_mock_data.dart';
import '../models/leaderboard_entry.dart';
import '../models/match_record.dart';
import '../models/player_profile.dart';
import 'match_repository.dart';

/// Gives the leaderboard screens their rows and uploads queued local matches
/// to Firestore when a cloud source is configured.
class LeaderboardRepository {
  LeaderboardRepository({
    CloudDataSource? cloud,
    DateTime Function()? now,
    this.limit = 50,
  }) : _cloud = cloud,
       _now = now ?? DateTime.now;

  final CloudDataSource? _cloud;
  final DateTime Function() _now;
  final int limit;

  bool get isCloudBacked => _cloud != null;

  /// Reads either the all-time (`global`) or current ISO-week (`YYYY-Www`)
  /// leaderboard from Firestore, falling back to mock entries without cloud.
  Future<List<LeaderboardEntry>> fetch(LeaderboardPeriod period) async {
    final cloud = _cloud;
    if (cloud == null) {
      return switch (period) {
        LeaderboardPeriod.global => MockCompetitionData.globalEntries,
        LeaderboardPeriod.weekly => MockCompetitionData.weeklyEntries,
      };
    }

    final periodId = switch (period) {
      LeaderboardPeriod.global => 'global',
      LeaderboardPeriod.weekly => Progression.weekId(_now()),
    };
    return cloudGuard(() => cloud.leaderboard(periodId, limit: limit));
  }

  /// Uploads every pending local match belonging to [player] to Firestore.
  /// Idempotent: if a match was already uploaded on a previous attempt, it is
  /// still marked uploaded locally without double-counting scores.
  Future<int> syncPendingScores(
    MatchRepository matches, {
    required PlayerProfile? player,
  }) async {
    final cloud = _cloud;
    if (cloud == null || player == null || player.isGuest) return 0;

    final pending = await matches.getPendingMatches();
    final mine = pending.where((m) => m.playerId == player.id).toList();
    if (mine.isEmpty) return 0;

    final localPlayer = await matches.getPlayer(player.id);
    final nickname = localPlayer?.nickname ?? player.nickname;
    final level = localPlayer?.level ?? player.level;
    var synced = 0;

    for (final match in mine) {
      try {
        await cloudGuard(
          () => cloud.uploadMatch(
            MatchUpload(
              matchId: match.id,
              playerId: match.playerId,
              nickname: nickname,
              level: level,
              totalScore: match.score,
              correctCount: match.correctCount,
              questionCount: match.questionCount,
              createdAt: match.playedAt,
            ),
          ),
        );
        await matches.markScoreUploaded(match.id);
        synced++;
      } catch (_) {
        await matches.recordUploadAttempt(match.id);
      }
    }

    if (synced > 0 && localPlayer != null) {
      try {
        await cloudGuard(
          () => cloud.updateProfile(
            player.copyWith(
              xp: localPlayer.xp,
              level: localPlayer.level,
              currentStreak: localPlayer.currentStreak,
              longestStreak: localPlayer.longestStreak,
            ),
          ),
        );
      } catch (_) {
        // Best-effort profile mirror; leaderboard rows are already synced.
      }
    }

    return synced;
  }
}
