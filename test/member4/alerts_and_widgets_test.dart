import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/services/notification_service.dart';
import 'package:quiz_arena/core/services/speech_service.dart';
import 'package:quiz_arena/data/datasources/firestore_data_source.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/data/models/player_profile.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/features/competition/challenge_alert_watcher.dart';
import 'package:quiz_arena/features/competition/challenge_detail_screen.dart';
import 'package:quiz_arena/features/competition/challenge_detail_view_model.dart';
import 'package:quiz_arena/features/competition/challenges_screen.dart';
import 'package:quiz_arena/features/competition/challenges_view_model.dart';
import 'package:quiz_arena/features/competition/leaderboard_view_model.dart';
import 'package:quiz_arena/features/competition/leaderboards_screen.dart';
import 'package:quiz_arena/features/competition/widgets/leaderboard_widgets.dart';

class _RecordingNotifications extends NotificationService {
  final List<({int id, String title, String body, String? payload})> shown = [];

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    shown.add((id: id, title: title, body: body, payload: payload));
  }
}

class _StreamChallengeRepo extends ChallengeRepository {
  _StreamChallengeRepo(this.controller) : super(seed: const []);
  final StreamController<List<Challenge>> controller;

  @override
  bool get isCloudBacked => true;

  @override
  Stream<List<Challenge>> watchAll() => controller.stream;
}

class _FakeSpeech extends SpeechService {
  String? spoken;

  @override
  Future<bool> speak(String text) async {
    spoken = text;
    return true;
  }

  @override
  Future<void> stop() async {}
}

class _FlakyLeaderboardRepo extends LeaderboardRepository {
  bool shouldFail = true;

  @override
  Future<List<LeaderboardEntry>> fetch(LeaderboardPeriod period) async {
    if (shouldFail) throw StateError('offline');
    return const [
      LeaderboardEntry(
        playerId: 'u1',
        nickname: 'Nour',
        points: 1200,
        accuracy: 90,
        gamesPlayed: 5,
      ),
    ];
  }
}

Challenge _item({
  required String id,
  ChallengeDirection direction = ChallengeDirection.received,
  ChallengeStatus status = ChallengeStatus.pending,
  int? opponentScore,
}) => Challenge(
  id: id,
  direction: direction,
  opponentName: 'Omar',
  category: 'Science',
  difficulty: 'medium',
  questionCount: 5,
  status: status,
  opponentScore: opponentScore,
);

void main() {
  group('ChallengeAlertWatcher', () {
    test('skips initial snapshot then alerts on new invite and opponent result', () async {
      final controller = StreamController<List<Challenge>>.broadcast();
      addTearDown(controller.close);
      final notifications = _RecordingNotifications();
      var alertsOn = true;

      final watcher = ChallengeAlertWatcher(
        challenges: _StreamChallengeRepo(controller),
        notifications: notifications,
        isEnabled: () => alertsOn,
      );
      watcher.start();
      addTearDown(watcher.stop);

      // Initial snapshot should not trigger notifications.
      controller.add([_item(id: 'existing')]);
      await Future<void>.delayed(Duration.zero);
      expect(notifications.shown, isEmpty);

      // New received challenge triggers invite alert with deep-link payload.
      controller.add([_item(id: 'existing'), _item(id: 'new-1')]);
      await Future<void>.delayed(Duration.zero);
      expect(notifications.shown, hasLength(1));
      expect(notifications.shown.first.title, contains('Omar'));
      expect(notifications.shown.first.payload, '/arena/challenge/new-1');

      // Opponent finishes existing challenge -> triggers result alert.
      controller.add([
        _item(id: 'existing', opponentScore: 740),
        _item(id: 'new-1'),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(notifications.shown, hasLength(2));
      expect(notifications.shown.last.title, 'Challenge result ready');
      expect(notifications.shown.last.payload, '/arena/challenge/existing');

      // Turning off alerts suppresses further notifications.
      alertsOn = false;
      controller.add([
        _item(id: 'existing', opponentScore: 740),
        _item(id: 'new-1'),
        _item(id: 'new-2'),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(notifications.shown, hasLength(2));
    });

    test('NotificationService.handleTap forwards payload to onTap route callback', () async {
      String? navigated;
      final service = _RecordingNotifications();
      await service.init(onTap: (route) => navigated = route);
      service.handleTap('/arena/challenge/c99');
      expect(navigated, '/arena/challenge/c99');
    });
  });

  group('Competition widget assertion & edge-case checks', () {
    testWidgets('LeaderboardPodium handles empty nickname without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: LeaderboardPodium(
              top: [
                RankedEntry(
                  rank: 1,
                  entry: LeaderboardEntry(
                    playerId: 'u1',
                    nickname: '   ',
                    points: 500,
                    accuracy: 80,
                    gamesPlayed: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChallengesScreen shows sign-in prompt and hides FAB for cloud guest', (
      tester,
    ) async {
      final cloud = FirestoreDataSource(FakeFirebaseFirestore());
      final repo = ChallengeRepository(
        cloud: cloud,
        currentPlayer: PlayerProfile.guest,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: repo),
            ChangeNotifierProvider(
              create: (_) => ChallengesViewModel(repo, isGuest: true)..load(),
            ),
          ],
          child: const MaterialApp(home: ChallengesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in to send and receive friend challenges.'),
        findsOneWidget,
      );
      expect(find.text('Challenge a friend'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LeaderboardsScreen read-aloud and retry recover cleanly', (
      tester,
    ) async {
      final speech = _FakeSpeech();
      final repo = _FlakyLeaderboardRepo();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SpeechService>.value(value: speech),
            Provider<LeaderboardRepository>.value(value: repo),
            ChangeNotifierProvider(
              create: (_) =>
                  LeaderboardViewModel(repo, currentPlayerId: 'u1')..load(),
            ),
          ],
          child: const MaterialApp(home: LeaderboardsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
      repo.shouldFail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Your rank: #1'), findsOneWidget);

      await tester.tap(find.byTooltip('Read rank aloud'));
      await tester.pump();
      expect(speech.spoken, contains('ranked number 1'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChallengeDetailScreen disables play button for expired challenge', (
      tester,
    ) async {
      final expiredChallenge = Challenge(
        id: 'old-1',
        direction: ChallengeDirection.received,
        opponentName: 'Sara',
        category: 'Science',
        difficulty: 'easy',
        questionCount: 5,
        status: ChallengeStatus.pending,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        playableQuestions: const [
          Question(
            id: 'q1',
            text: 'Sky color?',
            options: ['Blue', 'Red', 'Green', 'Pink'],
            correctIndex: 0,
          ),
        ],
      );
      final repo = ChallengeRepository(seed: [expiredChallenge]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: repo),
            ChangeNotifierProvider(
              create: (_) => ChallengeDetailViewModel(repo, 'old-1')..load(),
            ),
          ],
          child: const MaterialApp(home: ChallengeDetailScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(find.text('Challenge expired'), findsOneWidget);
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LeaderboardsScreen shows sign-in prompt for cloud guest', (
      tester,
    ) async {
      final cloud = FirestoreDataSource(FakeFirebaseFirestore());
      final repo = LeaderboardRepository(cloud: cloud);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: repo),
            ChangeNotifierProvider(
              create: (_) => LeaderboardViewModel(
                repo,
                currentPlayerId: 'guest',
                isGuest: true,
              )..load(),
            ),
          ],
          child: const MaterialApp(home: LeaderboardsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in to view global and weekly leaderboards.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChallengeDetailScreen hides play button when challenge is declined', (
      tester,
    ) async {
      final declinedChallenge = Challenge(
        id: 'dec-1',
        direction: ChallengeDirection.received,
        opponentName: 'Omar',
        category: 'History',
        difficulty: 'medium',
        questionCount: 5,
        status: ChallengeStatus.declined,
        playableQuestions: const [
          Question(
            id: 'q1',
            text: 'Year WWII ended?',
            options: ['1945', '1939', '1918', '1950'],
            correctIndex: 0,
          ),
        ],
      );
      final repo = ChallengeRepository(seed: [declinedChallenge]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: repo),
            ChangeNotifierProvider(
              create: (_) => ChallengeDetailViewModel(repo, 'dec-1')..load(),
            ),
          ],
          child: const MaterialApp(home: ChallengeDetailScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Play challenge'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
