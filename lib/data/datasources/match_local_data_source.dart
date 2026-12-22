import 'package:sqflite_sqlcipher/sqflite.dart';

import '../models/match_record.dart';
import '../models/player.dart';

/// The only class that writes SQL for players, matches and the upload queue.
class MatchLocalDataSource {
  final Database db;

  MatchLocalDataSource(this.db);

  /// Returns the player with this id, or null if not found.
  Future<Player?> getPlayer(String id) async {
    final rows = await db.query('players', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Player.fromMap(rows.first);
  }

  /// Adds the player, or updates them if they already exist.
  /// (Used when someone signs in or chooses guest mode.)
  /// Conflict strategy: REPLACE. If a row with the same id exists,
  /// the new values overwrite it, so there is never a duplicate player.
  Future<void> savePlayer(Player player) async {
    await db.insert(
      'players',
      player.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Saves a match, its answers, the player's new progress and
  /// (optionally) an upload-queue row in ONE transaction:
  /// either everything is saved or nothing is.
  Future<void> insertMatch(
    MatchRecord match,
    List<MatchAnswer> answers,
    Player updatedPlayer, {
    required bool queueUpload,
  }) async {
    await db.transaction((txn) async {
      await txn.insert('matches', match.toMap());
      for (final answer in answers) {
        await txn.insert('match_answers', answer.toMap());
      }
      await txn.update(
        'players',
        updatedPlayer.toMap(),
        where: 'id = ?',
        whereArgs: [updatedPlayer.id],
      );
      if (queueUpload) {
        await txn.insert('pending_scores', {
          'match_id': match.id,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  /// Returns the newest matches first, or only one category if given.
  Future<List<MatchRecord>> getMatches(
    String playerId, {
    String? category,
    int? limit,
  }) async {
    final rows = await db.query(
      'matches',
      where: category == null
          ? 'player_id = ?'
          : 'player_id = ? AND category = ?',
      whereArgs: category == null ? [playerId] : [playerId, category],
      orderBy: 'played_at DESC',
      limit: limit,
    );
    return rows.map(MatchRecord.fromMap).toList();
  }

  /// Returns the answers of one match.
  Future<List<MatchAnswer>> getAnswers(String matchId) async {
    final rows = await db.query(
      'match_answers',
      where: 'match_id = ?',
      whereArgs: [matchId],
    );
    return rows.map(MatchAnswer.fromMap).toList();
  }

  /// Calculates the profile totals with SQL (COUNT, SUM, MAX).
  Future<ProfileStats> getStats(String playerId) async {
    final totals = await db.rawQuery(
      '''SELECT COUNT(*) AS games,
                SUM(correct_count) AS correct,
                SUM(question_count) AS questions,
                MAX(score) AS best
         FROM matches WHERE player_id = ?''',
      [playerId],
    );
    final favorite = await db.rawQuery(
      '''SELECT category FROM matches WHERE player_id = ?
         GROUP BY category ORDER BY COUNT(*) DESC LIMIT 1''',
      [playerId],
    );

    final row = totals.first;
    final correct = (row['correct'] as int?) ?? 0;
    final questions = (row['questions'] as int?) ?? 0;
    return ProfileStats(
      gamesPlayed: row['games'] as int,
      accuracy: questions == 0 ? 0 : (correct * 100 ~/ questions),
      bestScore: (row['best'] as int?) ?? 0,
      favoriteCategory: favorite.isEmpty
          ? null
          : favorite.first['category'] as String,
    );
  }

  /// Returns the categories this player has played (for the filter chips).
  Future<List<String>> getCategories(String playerId) async {
    final rows = await db.rawQuery(
      'SELECT DISTINCT category FROM matches WHERE player_id = ? ORDER BY category',
      [playerId],
    );
    return rows.map((row) => row['category'] as String).toList();
  }

  /// True if the player already finished a daily game today.
  Future<bool> isDailyDoneToday(String playerId) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.rawQuery(
      '''SELECT COUNT(*) AS n FROM matches
         WHERE player_id = ? AND mode = 'daily' AND played_at LIKE ?''',
      [playerId, '$today%'],
    );
    return (rows.first['n'] as int) > 0;
  }

  /// Counts the scores still waiting to be uploaded (failed ones excluded).
  Future<int> countPendingScores() async {
    final rows = await db.rawQuery(
      "SELECT COUNT(*) AS n FROM pending_scores WHERE status != 'failed'",
    );
    return rows.first['n'] as int;
  }

  /// Returns matches that are still waiting in the upload queue, oldest first.
  Future<List<MatchRecord>> getPendingMatches() async {
    final rows = await db.rawQuery('''
      SELECT m.* FROM matches m
      INNER JOIN pending_scores p ON p.match_id = m.id
      WHERE p.status = 'pending'
      ORDER BY p.created_at ASC
    ''');
    return rows.map(MatchRecord.fromMap).toList();
  }

  /// Removes a queued score once uploaded so it will not be sent again.
  Future<void> markScoreUploaded(String matchId) async {
    await db.delete(
      'pending_scores',
      where: 'match_id = ?',
      whereArgs: [matchId],
    );
  }

  /// Increments the retry counter when an upload fails while offline.
  Future<void> recordUploadAttempt(String matchId) async {
    await db.rawUpdate(
      'UPDATE pending_scores SET attempts = attempts + 1 WHERE match_id = ?',
      [matchId],
    );
  }

  /// This player's queued uploads, oldest first.
  Future<List<PendingScore>> getPendingScores(String playerId) async {
    final rows = await db.rawQuery(
      '''SELECT ps.id, ps.attempts, m.id AS match_id, m.player_id, m.score,
                m.correct_count, m.question_count, m.played_at, p.nickname, p.level
         FROM pending_scores ps
         JOIN matches m ON m.id = ps.match_id
         JOIN players p ON p.id = m.player_id
         WHERE ps.status = 'pending' AND m.player_id = ?
         ORDER BY ps.id''',
      [playerId],
    );
    return [
      for (final r in rows)
        PendingScore(
          id: r['id'] as int,
          attempts: r['attempts'] as int,
          upload: MatchUpload(
            matchId: r['match_id'] as String,
            playerId: r['player_id'] as String,
            nickname: r['nickname'] as String,
            level: r['level'] as int,
            totalScore: r['score'] as int,
            correctCount: (r['correct_count'] as int?) ?? 0,
            questionCount: (r['question_count'] as int?) ?? 0,
            createdAt: DateTime.parse(r['played_at'] as String),
          ),
        ),
    ];
  }

  Future<void> markUploading(int id) => db.update(
    'pending_scores',
    {'status': 'processing'},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<void> deletePendingScore(int id) =>
      db.delete('pending_scores', where: 'id = ?', whereArgs: [id]);

  /// Counts one more failed attempt. After [maxAttempts] the row is 'failed'.
  Future<void> recordUploadFailure(int id, String error, int maxAttempts) =>
      db.rawUpdate(
        '''UPDATE pending_scores
           SET attempts = attempts + 1, last_error = ?,
               status = CASE WHEN attempts + 1 >= ? THEN 'failed'
                             ELSE 'pending' END
           WHERE id = ?''',
        [error, maxAttempts, id],
      );

  /// Rows left 'processing' when the app closed mid-upload go back to pending.
  Future<void> resetStuckUploads() => db.update('pending_scores', {
    'status': 'pending',
  }, where: "status = 'processing'");
}
