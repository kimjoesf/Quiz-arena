import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/player_profile.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/domain/progression.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/quiz_match_saver.dart';
import 'package:quiz_arena/features/quiz/quiz_result.dart';

import '../member5/test_db.dart';
import 'gameplay_test.dart' show question, category;

// Count attempts and optionally simulate a competing submission.
class TestChallenges extends ChallengeRepository {
  TestChallenges()
    : super(
        seed: [],
        loadQuestions: (_, _, count) async => List.filled(count, question),
      );

  bool rejectDuplicate = false;
  int submissions = 0;
  @override
  Future<bool> recordAttempt(
    String id, {
    required int score,
    required int timeMs,
    required List<ChallengeQuestion> questions,
  }) async {
    submissions++;
    if (rejectDuplicate) return false;
    return super.recordAttempt(
      id,
      score: score,
      timeMs: timeMs,
      questions: questions,
    );
  }
}

Future<QuizResult> challengeResult(TestChallenges challenges) async {
  final challenge = await challenges.sendChallenge(
    opponentName: 'Grace',
    category: 'Science',
    difficulty: 'easy',
    questionCount: 5,
  );
  return QuizResult(
    config: QuizConfig(
      mode: QuizMode.challenge,
      category: category,
      challengeId: challenge.id,
      questions: challenge.playableQuestions,
      amount: 5,
    ),
    players: [
      PlayerResult(
        name: 'Tester',
        bestStreak: 5,
        answers: [
          for (final q in challenge.playableQuestions)
            AnswerRecord(
              question: q,
              selectedIndex: 0,
              timeTakenMs: 3000,
              points: 185,
            ),
        ],
      ),
    ],
  );
}

void main() {
  final signedIn = PlayerProfile(
    id: 'p1',
    nickname: 'Tester',
    email: 'a@b.com',
    createdAt: DateTime(2026),
  );
  test('rejected challenge gives no XP, history or queued score', () async {
    final db = await openTestDb();
    addTearDown(db.close);
    final matches = MatchRepository(MatchLocalDataSource(db));
    await matches.savePlayer(testPlayer(xp: 120));
    final challenges = TestChallenges()..rejectDuplicate = true;
    final result = await challengeResult(challenges);
    final saver = QuizMatchSaver(
      matches,
      signedIn,
      challenges: challenges,
      applyProgress: Progression.applyQuizResult,
    );

    await expectLater(saver.save(result), throwsStateError);
    expect(challenges.submissions, 1);
    expect((await matches.getPlayer('p1'))!.xp, 120);
    expect(await matches.getMatches('p1'), isEmpty);
    expect(await matches.countPendingScores(), 0);
    expect(saver.xpEarned, isNull);
  });

  test(
    'retry after acceptance saves locally once without resubmitting',
    () async {
      final db = await openTestDb();
      addTearDown(db.close);
      final matches = MatchRepository(MatchLocalDataSource(db));
      final challenges = TestChallenges();
      final result = await challengeResult(challenges);
      final saver = QuizMatchSaver(
        matches,
        signedIn,
        challenges: challenges,
        applyProgress: Progression.applyQuizResult,
      );

      // No local profile yet. The challenge succeeds but the local save fails.
      await expectLater(saver.save(result), throwsStateError);
      expect(challenges.submissions, 1);
      expect(
        (await challenges.findById(result.config.challengeId!))!.hasMyResult,
        isTrue,
      );
      expect(await matches.getMatches('p1'), isEmpty);

      final player = testPlayer(xp: 120);
      await matches.savePlayer(player);
      await saver.save(result);
      await saver.save(result);

      expect(challenges.submissions, 1);
      expect(await matches.getMatches('p1'), hasLength(1));
      expect(await matches.getAnswers(saver.matchId), hasLength(5));
      expect(await matches.countPendingScores(), 1);
      final expected = Progression.applyQuizResult(player, result);
      expect((await matches.getPlayer('p1'))!.xp, expected.xp);
      expect(saver.xpEarned, expected.xp - player.xp);
    },
  );

  test(
    'guest saves remain local and daily completion cannot be submitted again',
    () async {
      final db = await openTestDb();
      addTearDown(db.close);
      await db.insert('players', {...testPlayer().toMap(), 'id': 'guest'});
      final matches = MatchRepository(MatchLocalDataSource(db));
      final player = PlayerProfile.guest();
      final config = QuizConfig(
        mode: QuizMode.daily,
        category: category,
        dailyDate: DateTime.now(),
      );
      final result = QuizResult(
        config: config,
        players: [
          PlayerResult(
            name: 'Guest',
            bestStreak: 0,
            answers: [
              const AnswerRecord(
                question: question,
                selectedIndex: null,
                timeTakenMs: 20000,
                points: 0,
                isTimeout: true,
              ),
            ],
          ),
        ],
      );
      final saver = QuizMatchSaver(matches, player);
      await saver.save(result);
      expect(saver.xpEarned, isNull);
      expect(await matches.countPendingScores(), 0);
      expect(await matches.isDailyDoneToday('guest'), true);
      final second = QuizMatchSaver(matches, player);
      await expectLater(second.save(result), throwsStateError);
      expect(await matches.getMatches('guest'), hasLength(1));
    },
  );
  test('finished match and answers are saved only once and signed-in score is queued', () async {
    final db = await openTestDb();
    addTearDown(db.close);
    final matches = MatchRepository(MatchLocalDataSource(db));
    await matches.savePlayer(testPlayer(xp: 120));
    final player = PlayerProfile(
      id: 'p1',
      nickname: 'Tester',
      email: 'a@b.com',
      createdAt: DateTime(2026),
    );
    final saver = QuizMatchSaver(matches, player);
    final result = QuizResult(
      config: const QuizConfig(mode: QuizMode.solo, category: category),
      players: [
        PlayerResult(
          name: 'Tester',
          bestStreak: 1,
          answers: [
            const AnswerRecord(
              question: question,
              selectedIndex: 0,
              timeTakenMs: 5000,
              points: 175,
            ),
          ],
        ),
      ],
    );
    await Future.wait([saver.save(result), saver.save(result)]);
    await saver.save(result);
    expect(await matches.getMatches('p1'), hasLength(1));
    expect(await matches.getAnswers(saver.matchId), hasLength(1));
    expect(await matches.countPendingScores(), 1);
    expect((await matches.getPlayer('p1'))!.xp, 120);
    final nextMatch = QuizMatchSaver(
      matches,
      player,
      applyProgress: (current, result) => testPlayer(xp: current.xp + 25),
    );
    await nextMatch.save(result);
    expect(nextMatch.xpEarned, 25);
    expect((await matches.getPlayer('p1'))!.xp, 145);
  });
}
