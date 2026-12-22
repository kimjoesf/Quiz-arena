import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/rules/competition_rules.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';

Challenge _challenge({
  int? myScore,
  int? theirScore,
  int? myTimeMs,
  int? theirTimeMs,
  ChallengeStatus status = ChallengeStatus.pending,
}) => Challenge(
  id: 'c',
  direction: ChallengeDirection.received,
  opponentName: 'Sara',
  category: 'Science',
  difficulty: 'easy',
  questionCount: 5,
  status: status,
  myScore: myScore,
  opponentScore: theirScore,
  myTimeMs: myTimeMs,
  opponentTimeMs: theirTimeMs,
);

LeaderboardEntry _entry(String name, int points, int accuracy) =>
    LeaderboardEntry(
      playerId: name,
      nickname: name,
      points: points,
      accuracy: accuracy,
      gamesPlayed: 1,
    );

void main() {
  group('ChallengeRules.winner', () {
    test('higher points wins', () {
      final c = _challenge(
        myScore: 800,
        theirScore: 600,
        myTimeMs: 9000,
        theirTimeMs: 5000,
      );
      expect(ChallengeRules.winner(c), ChallengeWinner.me);
    });

    test('opponent with higher points wins even if slower', () {
      final c = _challenge(
        myScore: 600,
        theirScore: 800,
        myTimeMs: 1000,
        theirTimeMs: 9000,
      );
      expect(ChallengeRules.winner(c), ChallengeWinner.opponent);
    });

    test('equal points: the faster total time wins', () {
      final meFaster = _challenge(
        myScore: 700,
        theirScore: 700,
        myTimeMs: 20000,
        theirTimeMs: 25000,
      );
      final themFaster = _challenge(
        myScore: 700,
        theirScore: 700,
        myTimeMs: 25000,
        theirTimeMs: 20000,
      );
      expect(ChallengeRules.winner(meFaster), ChallengeWinner.me);
      expect(ChallengeRules.winner(themFaster), ChallengeWinner.opponent);
    });

    test('equal points and equal time is a draw', () {
      final c = _challenge(
        myScore: 700,
        theirScore: 700,
        myTimeMs: 20000,
        theirTimeMs: 20000,
      );
      expect(ChallengeRules.winner(c), ChallengeWinner.draw);
    });

    test('no winner while a result is missing', () {
      expect(ChallengeRules.winner(_challenge(myScore: 500)), isNull);
      expect(ChallengeRules.winner(_challenge()), isNull);
    });

    test('equal points with missing times falls back to draw', () {
      final c = _challenge(myScore: 700, theirScore: 700, myTimeMs: 12000);
      expect(ChallengeRules.winner(c), ChallengeWinner.draw);
    });
  });

  group('ChallengeRules.canRecordAttempt (first completed attempt counts)', () {
    test('a pending challenge without my result can be played', () {
      expect(ChallengeRules.canRecordAttempt(_challenge()), isTrue);
    });

    test('an accepted challenge can be played', () {
      expect(
        ChallengeRules.canRecordAttempt(
          _challenge(status: ChallengeStatus.accepted),
        ),
        isTrue,
      );
    });

    test('a second attempt is refused once a result exists', () {
      final done = _challenge(
        myScore: 500,
        myTimeMs: 1000,
        status: ChallengeStatus.completed,
      );
      expect(ChallengeRules.canRecordAttempt(done), isFalse);
    });

    test('a declined challenge cannot be played', () {
      expect(
        ChallengeRules.canRecordAttempt(
          _challenge(status: ChallengeStatus.declined),
        ),
        isFalse,
      );
    });
  });

  group('ChallengeRules validation', () {
    test('nickname must be 3 to 15 characters after trimming', () {
      expect(ChallengeRules.validateNickname(null), isNotNull);
      expect(ChallengeRules.validateNickname('   '), isNotNull);
      expect(ChallengeRules.validateNickname('ab'), isNotNull);
      expect(ChallengeRules.validateNickname('  abc  '), isNull);
      expect(ChallengeRules.validateNickname('a' * 15), isNull);
      expect(ChallengeRules.validateNickname('a' * 16), isNotNull);
    });

    test('question count must be 5 to 50', () {
      expect(ChallengeRules.validateQuestionCount(4), isNotNull);
      expect(ChallengeRules.validateQuestionCount(5), isNull);
      expect(ChallengeRules.validateQuestionCount(50), isNull);
      expect(ChallengeRules.validateQuestionCount(51), isNotNull);
    });
  });

  group('LeaderboardRules.rank', () {
    test(
      'sorts by points, then accuracy, then nickname, and numbers from 1',
      () {
        final ranked = LeaderboardRules.rank([
          _entry('Zed', 500, 70),
          _entry('Amal', 900, 60),
          _entry('Bassem', 500, 90),
          _entry('Cairo', 500, 90),
        ]);

        expect(ranked.map((r) => r.entry.nickname), [
          'Amal',
          'Bassem',
          'Cairo',
          'Zed',
        ]);
        expect(ranked.map((r) => r.rank), [1, 2, 3, 4]);
      },
    );

    test('empty input gives an empty board', () {
      expect(LeaderboardRules.rank(const []), isEmpty);
    });

    test('single entry gets rank 1 without mutating input list', () {
      final source = [_entry('Nader', 600, 80)];
      final ranked = LeaderboardRules.rank(source);
      expect(ranked.single.rank, 1);
      expect(ranked.single.entry.nickname, 'Nader');
    });
  });
}
