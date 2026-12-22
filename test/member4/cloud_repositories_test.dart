import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/core/rules/competition_rules.dart';
import 'package:quiz_arena/data/datasources/firestore_data_source.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/player_profile.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';

import '../member5/test_db.dart';

List<Question> _questions(int count) => [
  for (var i = 0; i < count; i++)
    Question(
      id: 'q$i',
      text: 'Question ${i + 1}?',
      options: ['Correct $i', 'Wrong A', 'Wrong B', 'Wrong C'],
      correctIndex: 0,
    ),
];

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreDataSource cloud;
  late PlayerProfile mona;
  late PlayerProfile omar;

  setUp(() async {
    db = FakeFirebaseFirestore();
    cloud = FirestoreDataSource(db);
    mona = PlayerProfile(
      id: 'u_mona',
      nickname: 'Mona',
      email: 'mona@example.com',
      createdAt: DateTime.utc(2026, 12, 1),
      level: 2,
    );
    omar = PlayerProfile(
      id: 'u_omar',
      nickname: 'Omar',
      email: 'omar@example.com',
      createdAt: DateTime.utc(2026, 12, 1),
      level: 1,
    );
    await cloud.createProfile(mona);
    await cloud.createProfile(omar);
  });

  group('Cloud-backed ChallengeRepository (two-player flow)', () {
    test('end-to-end send, receive, accept, complete, and breakdown hydration', () async {
      final monaRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: () => mona,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );
      final omarRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: () => omar,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );

      final sent = await monaRepo.sendChallenge(
        opponentName: 'omar',
        category: 'Science',
        difficulty: 'medium',
        questionCount: 5,
      );
      expect(sent.opponentName, 'Omar');
      expect(sent.playableQuestions, hasLength(5));

      final omarInbox = await omarRepo.fetchAll();
      expect(omarInbox, hasLength(1));
      expect(omarInbox.single.direction, ChallengeDirection.received);
      expect(omarInbox.single.opponentName, 'Mona');
      expect(omarInbox.single.playableQuestions, hasLength(5));

      await omarRepo.respond(sent.id, accept: true);
      expect(
        (await omarRepo.findById(sent.id))!.status,
        ChallengeStatus.accepted,
      );

      final monaAnswers = [
        for (var i = 0; i < 5; i++)
          ChallengeQuestion(
            text: 'Question ${i + 1}?',
            correctAnswer: 'Correct $i',
            myCorrect: i < 4,
            opponentCorrect: false,
            myTimeMs: 3000,
            opponentTimeMs: 0,
          ),
      ];
      final omarAnswers = [
        for (var i = 0; i < 5; i++)
          ChallengeQuestion(
            text: 'Question ${i + 1}?',
            correctAnswer: 'Correct $i',
            myCorrect: i < 3,
            opponentCorrect: false,
            myTimeMs: 4000,
            opponentTimeMs: 0,
          ),
      ];

      expect(
        await monaRepo.recordAttempt(
          sent.id,
          score: 820,
          timeMs: 15000,
          questions: monaAnswers,
        ),
        isTrue,
      );
      expect(
        await omarRepo.recordAttempt(
          sent.id,
          score: 640,
          timeMs: 20000,
          questions: omarAnswers,
        ),
        isTrue,
      );
      // Second attempt by Omar is refused (first attempt counts).
      expect(
        await omarRepo.recordAttempt(
          sent.id,
          score: 999,
          timeMs: 5000,
          questions: omarAnswers,
        ),
        isFalse,
      );

      final monaView = (await monaRepo.findById(sent.id))!;
      final omarView = (await omarRepo.findById(sent.id))!;

      expect(ChallengeRules.winner(monaView), ChallengeWinner.me);
      expect(ChallengeRules.winner(omarView), ChallengeWinner.opponent);
      expect(monaView.questions, hasLength(5));
      expect(monaView.questions[3].myCorrect, isTrue);
      expect(monaView.questions[3].opponentCorrect, isFalse);
      expect(omarView.questions[3].myCorrect, isFalse);
      expect(omarView.questions[3].opponentCorrect, isTrue);
    });

    test('rejects unknown nickname, self-challenge, and guest player', () async {
      final monaRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: () => mona,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );
      final guestRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: PlayerProfile.guest,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );

      await expectLater(
        () => monaRepo.sendChallenge(
          opponentName: 'Nobody',
          category: 'Science',
          difficulty: 'easy',
          questionCount: 5,
        ),
        throwsA(isA<AppException>()),
      );

      await expectLater(
        () => monaRepo.sendChallenge(
          opponentName: 'Mona',
          category: 'Science',
          difficulty: 'easy',
          questionCount: 5,
        ),
        throwsA(isA<AppException>()),
      );

      await expectLater(
        () => guestRepo.sendChallenge(
          opponentName: 'Omar',
          category: 'Science',
          difficulty: 'easy',
          questionCount: 5,
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('declining a cloud challenge persists status and unknown id returns null', () async {
      final monaRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: () => mona,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );
      final omarRepo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: () => omar,
        loadQuestions: (_, _, amount) async => _questions(amount),
      );

      final sent = await monaRepo.sendChallenge(
        opponentName: 'OMAR',
        category: 'History',
        difficulty: 'hard',
        questionCount: 5,
      );
      await omarRepo.respond(sent.id, accept: false);

      final declined = await omarRepo.findById(sent.id);
      expect(declined, isNotNull);
      expect(declined!.status, ChallengeStatus.declined);
      expect(ChallengeRules.canRecordAttempt(declined), isFalse);
      expect(await omarRepo.findById('does-not-exist'), isNull);
    });
  });

  group('Cloud-backed LeaderboardRepository and offline score sync', () {
    test('uploads queued SQLite pending_scores once and updates global + weekly boards', () async {
      final sqlite = await openTestDb();
      addTearDown(sqlite.close);
      final matches = MatchRepository(MatchLocalDataSource(sqlite));
      final playedAt = DateTime.utc(2026, 12, 18, 12, 0);
      final leaderboards = LeaderboardRepository(
        cloud: cloud,
        now: () => playedAt,
      );

      final localPlayer = Player(
        id: mona.id,
        nickname: mona.nickname,
        xp: 120,
        level: 2,
        currentStreak: 2,
        longestStreak: 2,
        lastPlayedDate: playedAt,
      );
      await matches.savePlayer(localPlayer);

      await matches.saveMatch(
        MatchRecord(
          id: 'offline-m1',
          playerId: mona.id,
          mode: 'solo',
          category: 'Science',
          difficulty: 'medium',
          score: 700,
          correctCount: 4,
          questionCount: 5,
          durationSeconds: 25,
          playedAt: playedAt,
        ),
        const [],
        localPlayer,
        isSignedIn: true,
      );
      await matches.saveMatch(
        MatchRecord(
          id: 'offline-m2',
          playerId: mona.id,
          mode: 'solo',
          category: 'History',
          difficulty: 'medium',
          score: 500,
          correctCount: 3,
          questionCount: 5,
          durationSeconds: 30,
          playedAt: playedAt.add(const Duration(minutes: 10)),
        ),
        const [],
        localPlayer,
        isSignedIn: true,
      );

      expect(await matches.countPendingScores(), 2);

      final synced = await leaderboards.syncPendingScores(
        matches,
        player: mona,
      );
      expect(synced, 2);
      expect(await matches.countPendingScores(), 0);

      // Second sync is a clean no-op.
      expect(
        await leaderboards.syncPendingScores(matches, player: mona),
        0,
      );

      final global = await leaderboards.fetch(LeaderboardPeriod.global);
      final weekly = await leaderboards.fetch(LeaderboardPeriod.weekly);
      expect(global.single.points, 1200);
      expect(weekly.single.points, 700); // best single round in that week
      expect(global.single.gamesPlayed, 2);
    });

    test('guest sessions never upload pending scores', () async {
      final sqlite = await openTestDb();
      addTearDown(sqlite.close);
      final matches = MatchRepository(MatchLocalDataSource(sqlite));
      final leaderboards = LeaderboardRepository(cloud: cloud);

      expect(
        await leaderboards.syncPendingScores(
          matches,
          player: PlayerProfile.guest(),
        ),
        0,
      );
      expect(await leaderboards.fetch(LeaderboardPeriod.global), isEmpty);
    });
  });
}
