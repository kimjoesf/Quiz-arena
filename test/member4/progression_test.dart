import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/domain/progression.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/quiz_result.dart';

Player _player({
  int xp = 0,
  int level = 1,
  int currentStreak = 0,
  int longestStreak = 0,
  DateTime? lastPlayedDate,
}) => Player(
  id: 'u1',
  nickname: 'Nader',
  xp: xp,
  level: level,
  currentStreak: currentStreak,
  longestStreak: longestStreak,
  lastPlayedDate: lastPlayedDate,
);

void main() {
  group('Progression.weekId', () {
    test('formats ISO 8601 week ids starting on Monday', () {
      expect(Progression.weekId(DateTime.utc(2026, 12, 14)), '2026-W51');
      expect(Progression.weekId(DateTime.utc(2026, 12, 20)), '2026-W51');
      expect(Progression.weekId(DateTime.utc(2026, 12, 21)), '2026-W52');
    });

    test('handles New Year boundary week numbers', () {
      expect(Progression.weekId(DateTime.utc(2026, 1, 1)), '2026-W01');
      expect(Progression.weekId(DateTime.utc(2026, 12, 31)), '2026-W53');
    });
  });

  group('Progression XP and levels', () {
    test('awards minimum XP for finished round and adds perfect/daily bonuses', () {
      expect(
        Progression.xpForMatch(score: 0, correctCount: 0, questionCount: 5),
        Progression.minMatchXp,
      );
      expect(
        Progression.xpForMatch(score: 800, correctCount: 4, questionCount: 5),
        80,
      );
      expect(
        Progression.xpForMatch(score: 1000, correctCount: 5, questionCount: 5),
        100 + Progression.perfectRoundBonus,
      );
      expect(
        Progression.xpForMatch(
          score: 1000,
          correctCount: 5,
          questionCount: 5,
          isDaily: true,
        ),
        100 + Progression.perfectRoundBonus + Progression.dailyChallengeBonus,
      );
      expect(
        Progression.xpForMatch(score: 500, correctCount: 0, questionCount: 0),
        0,
      );
    });

    test('level scales every 500 XP starting from level 1', () {
      expect(Progression.levelForXp(-10), 1);
      expect(Progression.levelForXp(0), 1);
      expect(Progression.levelForXp(499), 1);
      expect(Progression.levelForXp(500), 2);
      expect(Progression.levelForXp(1499), 3);
      expect(Progression.levelForXp(1500), 4);
    });
  });

  group('Progression streaks and applyMatch', () {
    test('first game starts streak at 1 and updates longest streak', () {
      final now = DateTime.utc(2026, 12, 20, 14, 0);
      final updated = Progression.applyMatch(
        _player(),
        score: 600,
        correctCount: 4,
        questionCount: 5,
        playedAt: now,
      );

      expect(updated.xp, 60);
      expect(updated.level, 1);
      expect(updated.currentStreak, 1);
      expect(updated.longestStreak, 1);
      expect(updated.lastPlayedDate, now);
    });

    test('playing again the same day preserves streak without double increment', () {
      final earlier = DateTime.utc(2026, 12, 20, 9, 0);
      final later = DateTime.utc(2026, 12, 20, 21, 0);
      final updated = Progression.applyMatch(
        _player(
          xp: 480,
          currentStreak: 3,
          longestStreak: 5,
          lastPlayedDate: earlier,
        ),
        score: 400,
        correctCount: 3,
        questionCount: 5,
        playedAt: later,
      );

      expect(updated.xp, 520);
      expect(updated.level, 2);
      expect(updated.currentStreak, 3);
      expect(updated.longestStreak, 5);
    });

    test('consecutive calendar day increments streak and updates longest', () {
      final yesterday = DateTime.utc(2026, 12, 19, 23, 30);
      final today = DateTime.utc(2026, 12, 20, 8, 0);
      final updated = Progression.applyMatch(
        _player(
          currentStreak: 4,
          longestStreak: 4,
          lastPlayedDate: yesterday,
        ),
        score: 300,
        correctCount: 2,
        questionCount: 5,
        playedAt: today,
      );

      expect(updated.currentStreak, 5);
      expect(updated.longestStreak, 5);
    });

    test('missing a day resets current streak to 1 while keeping longest', () {
      final threeDaysAgo = DateTime.utc(2026, 12, 17);
      final today = DateTime.utc(2026, 12, 20);
      final updated = Progression.applyMatch(
        _player(
          currentStreak: 6,
          longestStreak: 6,
          lastPlayedDate: threeDaysAgo,
        ),
        score: 200,
        correctCount: 2,
        questionCount: 5,
        playedAt: today,
      );

      expect(updated.currentStreak, 1);
      expect(updated.longestStreak, 6);
    });

    test('applyQuizResult grants daily bonus for daily quiz mode', () {
      final config = QuizConfig(
        mode: QuizMode.daily,
        category: const Category(id: '9', name: 'General Knowledge'),
        difficulty: 'medium',
        amount: 5,
        dailyDate: DateTime.utc(2026, 12, 20),
      );
      const q = Question(
        id: 'q1',
        text: 'Capital of Egypt?',
        options: ['Cairo', 'Alexandria', 'Luxor', 'Aswan'],
        correctIndex: 0,
      );
      final answers = List.generate(
        5,
        (_) => const AnswerRecord(
          question: q,
          selectedIndex: 0,
          timeTakenMs: 2400,
          points: 100,
        ),
      );
      final result = QuizResult(
        config: config,
        players: [
          PlayerResult(name: 'Nader', bestStreak: 5, answers: answers),
        ],
      );

      final updated = Progression.applyQuizResult(
        _player(),
        result,
        playedAt: DateTime.utc(2026, 12, 20),
      );
      expect(
        updated.xp,
        50 + Progression.perfectRoundBonus + Progression.dailyChallengeBonus,
      );
    });

    test('negative score clamps to minimum XP and daily bonus still applies', () {
      expect(
        Progression.xpForMatch(
          score: -50,
          correctCount: 0,
          questionCount: 5,
          isDaily: true,
        ),
        Progression.minMatchXp + Progression.dailyChallengeBonus,
      );
    });

    test('three consecutive days grow current and longest streak to 3', () {
      var p = _player();
      for (var day = 18; day <= 20; day++) {
        p = Progression.applyMatch(
          p,
          score: 200,
          correctCount: 2,
          questionCount: 5,
          playedAt: DateTime.utc(2026, 12, day, 15, 0),
        );
      }
      expect(p.currentStreak, 3);
      expect(p.longestStreak, 3);
      expect(p.xp, 60);
    });
  });
}
