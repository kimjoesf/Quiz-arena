import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db.dart';

const answer = MatchAnswer(
  matchId: 'm1',
  question: 'Q?',
  chosenAnswer: 'A',
  correctAnswer: 'A',
  isCorrect: true,
  timeTakenMs: 1000,
);

void main() {
  late Database db;
  late MatchLocalDataSource source;

  setUp(() async {
    db = await openTestDb();
    source = MatchLocalDataSource(db);
    await source.savePlayer(testPlayer());
  });

  tearDown(() => db.close());

  test('saves match, answers, new player progress and upload row', () async {
    await source.insertMatch(
      testMatch('m1'),
      [answer],
      testPlayer(xp: 50, streak: 1),
      queueUpload: true,
    );

    expect((await source.getMatches('p1')).single.id, 'm1');
    expect((await source.getAnswers('m1')).single.isCorrect, true);
    final player = await source.getPlayer('p1');
    expect(player!.xp, 50);
    expect(player.currentStreak, 1);
    expect(await source.countPendingScores(), 1);
  });

  test(
    'saving the same player twice keeps one row with the new values',
    () async {
      await source.insertMatch(
        testMatch('m1'),
        [],
        testPlayer(),
        queueUpload: false,
      );
      await source.savePlayer(testPlayer(xp: 70, streak: 2));

      expect((await db.query('players')).length, 1);
      expect((await source.getPlayer('p1'))!.xp, 70);
      expect((await source.getMatches('p1')).length, 1); // match is kept
    },
  );

  test('guest match is saved without an upload row', () async {
    await source.insertMatch(
      testMatch('m1'),
      [answer],
      testPlayer(),
      queueUpload: false,
    );

    expect(await source.countPendingScores(), 0);
  });

  test('transaction saves nothing if one part fails', () async {
    await source.insertMatch(
      testMatch('m1'),
      [],
      testPlayer(),
      queueUpload: false,
    );
    // Same id again -> the insert fails, so nothing else may be saved.
    await expectLater(
      source.insertMatch(
        testMatch('m1'),
        [answer],
        testPlayer(xp: 999),
        queueUpload: true,
      ),
      throwsA(anything),
    );

    expect(await source.getAnswers('m1'), isEmpty);
    expect((await source.getPlayer('p1'))!.xp, 0);
    expect(await source.countPendingScores(), 0);
  });

  test('matches come newest first', () async {
    for (final (id, days) in [('old', 3), ('new', 0)]) {
      await source.insertMatch(
        testMatch(id, daysAgo: days),
        [],
        testPlayer(),
        queueUpload: false,
      );
    }

    final matches = await source.getMatches('p1');
    expect(matches.map((m) => m.id), ['new', 'old']);
  });

  test('stats are calculated from the matches', () async {
    for (final (id, score) in [('a', 100), ('b', 300)]) {
      await source.insertMatch(
        testMatch(id, score: score),
        [],
        testPlayer(),
        queueUpload: false,
      );
    }

    final stats = await source.getStats('p1');
    expect(stats.gamesPlayed, 2);
    expect(stats.accuracy, 50); // 4 correct out of 8
    expect(stats.bestScore, 300);
    expect(stats.favoriteCategory, 'Science');
  });

  test('daily is done only after a daily game today', () async {
    await source.insertMatch(
      testMatch('y', mode: 'daily', daysAgo: 1),
      [],
      testPlayer(),
      queueUpload: false,
    );
    expect(await source.isDailyDoneToday('p1'), false);

    await source.insertMatch(
      testMatch('t', mode: 'daily'),
      [],
      testPlayer(),
      queueUpload: false,
    );
    expect(await source.isDailyDoneToday('p1'), true);
  });

  test('deleting a match also deletes its answers (foreign key)', () async {
    await source.insertMatch(
      testMatch('m1'),
      [answer],
      testPlayer(),
      queueUpload: true,
    );
    await db.delete('matches', where: 'id = ?', whereArgs: ['m1']);

    expect(await source.getAnswers('m1'), isEmpty);
    expect(await source.countPendingScores(), 0);
  });
}
