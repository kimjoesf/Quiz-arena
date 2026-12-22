import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/player_profile.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/quiz_match_saver.dart';
import 'package:quiz_arena/features/quiz/quiz_result.dart';

import '../member5/test_db.dart';
import 'gameplay_test.dart' show question, category;

void main() {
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
