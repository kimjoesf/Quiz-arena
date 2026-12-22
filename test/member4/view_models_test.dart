import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/rules/competition_rules.dart';
import 'package:quiz_arena/data/mock/competition_mock_data.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/features/competition/challenge_detail_view_model.dart';
import 'package:quiz_arena/features/competition/challenges_view_model.dart';
import 'package:quiz_arena/features/competition/leaderboard_view_model.dart';

/// A repository that always fails, to test the error paths.
class _FailingLeaderboardRepository extends LeaderboardRepository {
  @override
  Future<List<LeaderboardEntry>> fetch(LeaderboardPeriod period) async =>
      throw StateError('network down');
}

void main() {
  group('LeaderboardViewModel', () {
    test('loads global ranking with podium and the rest', () async {
      final vm = LeaderboardViewModel(
        LeaderboardRepository(),
        currentPlayerId: MockCompetitionData.currentPlayerId,
      );
      await vm.load();

      expect(vm.isLoading, isFalse);
      expect(vm.podium.length, 3);
      expect(vm.podium.first.rank, 1);
      expect(vm.others.first.rank, 4);
      expect(vm.ranked.length, MockCompetitionData.globalEntries.length);
    });

    test('switching to weekly loads the weekly table', () async {
      final vm = LeaderboardViewModel(
        LeaderboardRepository(),
        currentPlayerId: MockCompetitionData.currentPlayerId,
      );
      await vm.load();
      await vm.setPeriod(LeaderboardPeriod.weekly);

      expect(vm.period, LeaderboardPeriod.weekly);
      expect(vm.ranked.length, MockCompetitionData.weeklyEntries.length);
    });

    test('finds the current player and reports their rank', () async {
      final vm = LeaderboardViewModel(
        LeaderboardRepository(),
        currentPlayerId: MockCompetitionData.currentPlayerId,
      );
      await vm.load();

      expect(vm.myEntry, isNotNull);
      expect(vm.myEntry!.entry.nickname, 'You');
      expect(vm.myEntry!.rank, 8);
    });

    test(
      'player missing from the board has no rank (empty state, no crash)',
      () async {
        final vm = LeaderboardViewModel(
          LeaderboardRepository(),
          currentPlayerId: 'nobody',
        );
        await vm.load();

        expect(vm.myEntry, isNull);
        expect(vm.ranked, isNotEmpty);
      },
    );

      test(
        'a failing repository sets an error message instead of throwing',
        () async {
          final vm = LeaderboardViewModel(
            _FailingLeaderboardRepository(),
            currentPlayerId: 'guest',
          );
          await vm.load();

          expect(vm.errorMessage, isNotNull);
          expect(vm.isLoading, isFalse);
          expect(vm.ranked, isEmpty);
          expect(vm.speechSummary(), contains('no scores'));
        },
      );

      test('speechSummary describes player rank or top player when unranked', () async {
        final rankedVm = LeaderboardViewModel(
          LeaderboardRepository(),
          currentPlayerId: MockCompetitionData.currentPlayerId,
        );
        await rankedVm.load();
        expect(rankedVm.speechSummary(), contains('ranked number 8'));

        final unrankedVm = LeaderboardViewModel(
          LeaderboardRepository(),
          currentPlayerId: 'nobody',
        );
        await unrankedVm.load();
        expect(unrankedVm.speechSummary(), contains('Top player'));
      });

      test('refresh runs onSyncPending for signed-in users before reloading', () async {
        var synced = 0;
        final vm = LeaderboardViewModel(
          LeaderboardRepository(),
          currentPlayerId: MockCompetitionData.currentPlayerId,
          isGuest: false,
          onSyncPending: () async => synced++,
        );
        await vm.refresh();
        expect(synced, 1);
        expect(vm.ranked, isNotEmpty);
      });
    });

  group('ChallengesViewModel', () {
    late ChallengeRepository repository;
    late ChallengesViewModel vm;

    setUp(() async {
      repository = ChallengeRepository();
      vm = ChallengesViewModel(repository);
      await vm.load();
    });

    test('shows received challenges first and splits by tab', () {
      expect(vm.direction, ChallengeDirection.received);
      expect(
        vm.visible.every((c) => c.direction == ChallengeDirection.received),
        isTrue,
      );

      vm.setDirection(ChallengeDirection.sent);
      expect(
        vm.visible.every((c) => c.direction == ChallengeDirection.sent),
        isTrue,
      );
    });

    test(
      'accept and decline change the status of a received challenge',
      () async {
        await vm.accept('c1');
        expect(
          (await repository.findById('c1'))!.status,
          ChallengeStatus.accepted,
        );

        await vm.decline('c1');
        expect(
          (await repository.findById('c1'))!.status,
          ChallengeStatus.declined,
        );
      },
    );

    test('sending a valid challenge adds it to the Sent tab', () async {
      final error = await vm.sendChallenge(
        opponentName: 'Hana',
        category: 'Sports',
        difficulty: 'hard',
        questionCount: 15,
      );

      expect(error, isNull);
      expect(vm.direction, ChallengeDirection.sent);
      expect(vm.visible.any((c) => c.opponentName == 'Hana'), isTrue);
    });

    test(
      'sending with a bad nickname returns an error and sends nothing',
      () async {
        final before = (await repository.fetchAll()).length;
        final error = await vm.sendChallenge(
          opponentName: 'ab',
          category: 'Sports',
          difficulty: 'hard',
          questionCount: 10,
        );

        expect(error, isNotNull);
        expect((await repository.fetchAll()).length, before);
      },
    );

    test('sending with 51 questions returns an error', () async {
      final error = await vm.sendChallenge(
        opponentName: 'Hana',
        category: 'Sports',
        difficulty: 'hard',
        questionCount: 51,
      );
      expect(error, ChallengeRules.validateQuestionCount(51));
    });
  });

  group('ChallengeDetailViewModel', () {
    test('loads a finished challenge and computes the winner', () async {
      final vm = ChallengeDetailViewModel(ChallengeRepository(), 'c2');
      await vm.load();

      expect(vm.challenge, isNotNull);
      expect(vm.winner, ChallengeWinner.me);
      expect(vm.notFound, isFalse);
    });

    test(
      'equal points are decided by time for the geography challenge',
      () async {
        final vm = ChallengeDetailViewModel(ChallengeRepository(), 'c4');
        await vm.load();

        expect(vm.winner, ChallengeWinner.me);
      },
    );

    test('unknown id reports not found instead of throwing', () async {
      final vm = ChallengeDetailViewModel(ChallengeRepository(), 'missing');
      await vm.load();

      expect(vm.notFound, isTrue);
      expect(vm.winner, isNull);
    });

    test('a pending challenge has no winner yet', () async {
      final vm = ChallengeDetailViewModel(ChallengeRepository(), 'c1');
      await vm.load();

      expect(vm.winner, isNull);
    });
  });

  group(
    'ChallengeRepository.recordAttempt (first completed attempt counts)',
    () {
      test(
        'the first attempt is saved and a repeated upload is ignored',
        () async {
          final repository = ChallengeRepository();

          final first = await repository.recordAttempt(
            'c1',
            score: 500,
            timeMs: 12000,
            questions: const [],
          );
          final second = await repository.recordAttempt(
            'c1',
            score: 990,
            timeMs: 3000,
            questions: const [],
          );

          expect(first, isTrue);
          expect(second, isFalse);
          final saved = (await repository.findById('c1'))!;
          expect(saved.myScore, 500);
          expect(saved.status, ChallengeStatus.completed);
        },
      );

      test('an unknown challenge id throws instead of creating data', () async {
        final repository = ChallengeRepository();
        expect(
          () => repository.respond('nope', accept: true),
          throwsStateError,
        );
      });
    },
  );
}
