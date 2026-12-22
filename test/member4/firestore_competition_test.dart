import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/firestore_data_source.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/domain/progression.dart';

const _sampleQuestions = [
  Question(
    id: 'q1',
    text: 'What is the chemical symbol for gold?',
    options: ['Au', 'Ag', 'Fe', 'Cu'],
    correctIndex: 0,
  ),
  Question(
    id: 'q2',
    text: 'Which planet is closest to the Sun?',
    options: ['Venus', 'Mercury', 'Mars', 'Earth'],
    correctIndex: 1,
  ),
];

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreDataSource cloud;

  setUp(() {
    db = FakeFirebaseFirestore();
    cloud = FirestoreDataSource(db);
  });

  group('FirestoreDataSource.uploadMatch conflict rules', () {
    test('retried match upload is idempotent and does not double-count', () async {
      final playedAt = DateTime.utc(2026, 12, 16, 10, 0);
      final upload = MatchUpload(
        matchId: 'match-1',
        playerId: 'u1',
        nickname: 'Mona',
        level: 2,
        totalScore: 750,
        correctCount: 4,
        questionCount: 5,
        createdAt: playedAt,
      );

      expect(await cloud.uploadMatch(upload), isTrue);
      expect(await cloud.uploadMatch(upload), isFalse);

      final global = await cloud.leaderboard('global');
      expect(global, hasLength(1));
      expect(global.single.points, 750);
      expect(global.single.gamesPlayed, 1);
      expect(global.single.accuracy, 80);
    });

    test('global accumulates scores while weekly keeps only the best score', () async {
      final weekDate = DateTime.utc(2026, 12, 16);
      final weekId = Progression.weekId(weekDate);

      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'm1',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 800,
          correctCount: 4,
          questionCount: 5,
          createdAt: weekDate,
        ),
      );
      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'm2',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 500,
          correctCount: 3,
          questionCount: 5,
          createdAt: weekDate.add(const Duration(hours: 2)),
        ),
      );
      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'm3',
          playerId: 'u1',
          nickname: 'Mona',
          level: 3,
          totalScore: 950,
          correctCount: 5,
          questionCount: 5,
          createdAt: weekDate.add(const Duration(days: 1)),
        ),
      );

      final global = await cloud.leaderboard('global');
      final weekly = await cloud.leaderboard(weekId);

      expect(global.single.points, 2250);
      expect(global.single.gamesPlayed, 3);
      expect(global.single.accuracy, 80); // 12 / 15 = 80%
      expect(weekly.single.points, 950);
      expect(weekly.single.gamesPlayed, 3);
    });

    test('lower weekly score does not overwrite higher weekly best', () async {
      final weekDate = DateTime.utc(2026, 12, 17);
      final weekId = Progression.weekId(weekDate);

      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'm-high',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 900,
          correctCount: 5,
          questionCount: 5,
          createdAt: weekDate,
        ),
      );
      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'm-low',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 300,
          correctCount: 2,
          questionCount: 5,
          createdAt: weekDate.add(const Duration(hours: 1)),
        ),
      );

      final weekly = await cloud.leaderboard(weekId);
      expect(weekly.single.points, 900);
    });

    test('different ISO weeks stay isolated while global sums across weeks', () async {
      final week1 = DateTime.utc(2026, 12, 16);
      final week2 = DateTime.utc(2026, 12, 23);

      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'w1-m1',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 700,
          correctCount: 4,
          questionCount: 5,
          createdAt: week1,
        ),
      );
      await cloud.uploadMatch(
        MatchUpload(
          matchId: 'w2-m1',
          playerId: 'u1',
          nickname: 'Mona',
          level: 2,
          totalScore: 450,
          correctCount: 3,
          questionCount: 5,
          createdAt: week2,
        ),
      );

      final boardW1 = await cloud.leaderboard(Progression.weekId(week1));
      final boardW2 = await cloud.leaderboard(Progression.weekId(week2));
      final global = await cloud.leaderboard('global');

      expect(boardW1.single.points, 700);
      expect(boardW2.single.points, 450);
      expect(global.single.points, 1150);
    });

    test('leaderboard respects limit and descending score order', () async {
      final at = DateTime.utc(2026, 12, 20);
      for (final (id, name, score) in [
        ('u1', 'Ali', 300),
        ('u2', 'Mona', 900),
        ('u3', 'Omar', 650),
      ]) {
        await cloud.uploadMatch(
          MatchUpload(
            matchId: 'm-$id',
            playerId: id,
            nickname: name,
            level: 1,
            totalScore: score,
            createdAt: at,
          ),
        );
      }

      final topTwo = await cloud.leaderboard('global', limit: 2);
      expect(topTwo.map((e) => e.nickname), ['Mona', 'Omar']);
    });
  });

  group('FirestoreDataSource challenges and first-attempt-only rule', () {
    test('stores exact questions, streams to both participants, and updates status', () async {
      final challenge = Challenge(
        id: 'ch-1',
        direction: ChallengeDirection.sent,
        challengerId: 'u1',
        challengerName: 'Mona',
        opponentId: 'u2',
        opponentName: 'Omar',
        category: 'Science',
        difficulty: 'easy',
        questionCount: 2,
        status: ChallengeStatus.pending,
        playableQuestions: _sampleQuestions,
        createdAt: DateTime.utc(2026, 12, 18),
      );

      await cloud.createChallenge(challenge);

      final monaList = await cloud.watchChallenges('u1').first;
      final omarList = await cloud.watchChallenges('u2').first;
      expect(monaList, hasLength(1));
      expect(omarList, hasLength(1));
      expect(omarList.single.playableQuestions, hasLength(2));
      expect(omarList.single.playableQuestions.first.options, ['Au', 'Ag', 'Fe', 'Cu']);

      await cloud.updateChallengeStatus('ch-1', ChallengeStatus.accepted);
      final updated = await cloud.getChallenge('ch-1');
      expect(updated!.status, ChallengeStatus.accepted);
      expect(updated.playableQuestions, hasLength(2));
    });

    test('submitChallengeResult accepts only the first completed attempt', () async {
      final challenge = Challenge(
        id: 'ch-2',
        direction: ChallengeDirection.sent,
        challengerId: 'u1',
        challengerName: 'Mona',
        opponentId: 'u2',
        opponentName: 'Omar',
        category: 'Science',
        difficulty: 'easy',
        questionCount: 2,
        status: ChallengeStatus.pending,
        playableQuestions: _sampleQuestions,
        createdAt: DateTime.utc(2026, 12, 18),
      );
      await cloud.createChallenge(challenge);

      final first = await cloud.submitChallengeResult(
        'ch-2',
        const ChallengeResult(
          playerId: 'u2',
          score: 650,
          timeMs: 14000,
          answers: [
            ChallengeAnswer(
              text: 'What is the chemical symbol for gold?',
              correctAnswer: 'Au',
              isCorrect: true,
              timeMs: 6000,
            ),
            ChallengeAnswer(
              text: 'Which planet is closest to the Sun?',
              correctAnswer: 'Mercury',
              isCorrect: false,
              timeMs: 8000,
            ),
          ],
        ),
      );
      final second = await cloud.submitChallengeResult(
        'ch-2',
        const ChallengeResult(playerId: 'u2', score: 9999, timeMs: 500),
      );

      expect(first, isTrue);
      expect(second, isFalse);

      final results = await cloud.getChallengeResults('ch-2');
      expect(results['u2']!.score, 650);
      expect(results['u2']!.timeMs, 14000);
      expect(results['u2']!.answers, hasLength(2));
      expect(results['u2']!.answers.first.isCorrect, isTrue);

      final refreshed = await cloud.getChallenge('ch-2');
      expect(refreshed!.completedBy, contains('u2'));
    });

    test('submitChallengeResult throws AppException when challenge is missing', () async {
      await expectLater(
        () => cloud.submitChallengeResult(
          'missing-id',
          const ChallengeResult(playerId: 'u1', score: 100, timeMs: 1000),
        ),
        throwsA(isA<AppException>()),
      );
    });
  });
}
