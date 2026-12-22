import 'dart:math';

import '../data/models/player.dart';
import '../features/quiz/quiz_config.dart';
import '../features/quiz/quiz_result.dart';

// Progression helpers: weekly leaderboard ids plus XP, level and streak rules.
class Progression {
  Progression._();

  static const int xpPerLevel = 500;
  static const int minMatchXp = 10;
  static const int perfectRoundBonus = 25;
  static const int dailyChallengeBonus = 50;

  /// The id of the weekly leaderboard a date belongs to, e.g. "2026-W51".
  /// Weeks start on Monday (ISO 8601 week numbers).
  static String weekId(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final thursday = day.add(Duration(days: 4 - day.weekday));
    final firstDay = DateTime.utc(thursday.year, 1, 1);
    final week = thursday.difference(firstDay).inDays ~/ 7 + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }

  /// Calculates the XP earned from a finished round.
  static int xpForMatch({
    required int score,
    required int correctCount,
    required int questionCount,
    bool isDaily = false,
  }) {
    if (questionCount <= 0) return 0;
    final fromScore = max(0, score) ~/ 10;
    final perfect = correctCount >= questionCount ? perfectRoundBonus : 0;
    final daily = isDaily ? dailyChallengeBonus : 0;
    return max(minMatchXp, fromScore) + perfect + daily;
  }

  /// Converts cumulative XP into a 1-based level (500 XP per level).
  static int levelForXp(int xp) {
    if (xp <= 0) return 1;
    return (xp ~/ xpPerLevel) + 1;
  }

  /// Updates the daily play streak based on calendar days (UTC).
  /// Playing multiple rounds on the same day keeps the streak unchanged.
  static int nextStreak({
    required int currentStreak,
    required DateTime? lastPlayedDate,
    required DateTime now,
  }) {
    if (lastPlayedDate == null) return 1;
    final prevDay = DateTime.utc(
      lastPlayedDate.year,
      lastPlayedDate.month,
      lastPlayedDate.day,
    );
    final today = DateTime.utc(now.year, now.month, now.day);
    final gap = today.difference(prevDay).inDays;
    if (gap <= 0) return currentStreak < 1 ? 1 : currentStreak;
    if (gap == 1) return currentStreak + 1;
    return 1;
  }

  /// Returns an updated [Player] after completing a round.
  static Player applyMatch(
    Player player, {
    required int score,
    required int correctCount,
    required int questionCount,
    bool isDaily = false,
    DateTime? playedAt,
  }) {
    final now = playedAt ?? DateTime.now();
    final gained = xpForMatch(
      score: score,
      correctCount: correctCount,
      questionCount: questionCount,
      isDaily: isDaily,
    );
    final totalXp = player.xp + gained;
    final streak = nextStreak(
      currentStreak: player.currentStreak,
      lastPlayedDate: player.lastPlayedDate,
      now: now,
    );
    return Player(
      id: player.id,
      nickname: player.nickname,
      xp: totalXp,
      level: levelForXp(totalXp),
      currentStreak: streak,
      longestStreak: max(player.longestStreak, streak),
      lastPlayedDate: now,
    );
  }

  /// Adapter for [QuizMatchSaver.applyProgress].
  static Player applyQuizResult(
    Player player,
    QuizResult result, {
    DateTime? playedAt,
  }) {
    final best = result.players.first;
    return applyMatch(
      player,
      score: best.score,
      correctCount: best.correct,
      questionCount: best.total,
      isDaily: result.config.mode == QuizMode.daily,
      playedAt: playedAt,
    );
  }
}
