import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quiz_arena/core/services/speech_service.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/models/player.dart';
import 'package:quiz_arena/data/models/player_profile.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:quiz_arena/data/repositories/quiz_question_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/auth/auth_view_model.dart';
import 'package:quiz_arena/features/home/home_view_model.dart';
import 'package:quiz_arena/features/profile/profile_view_model.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/quiz_result.dart';
import 'package:quiz_arena/features/quiz/quiz_screen.dart';

import 'gameplay_test.dart' show TestApi, category, question;

class TestAuth extends Mock implements AuthViewModel {}

class TestHome extends Mock implements HomeViewModel {}

class TestProfile extends Mock implements ProfileViewModel {}

class TestSpeech extends SpeechService {
  @override
  Future<void> stop() async {}
  @override
  Future<bool> speak(String text) async => true;
  @override
  Future<String?> listen() async => 'A';
}

class TestMatches implements MatchRepository {
  int writes = 0;
  @override
  Future<Player?> getPlayer(String id) async => Player(
    id: id,
    nickname: 'Guest',
    xp: 0,
    level: 1,
    currentStreak: 0,
    longestStreak: 0,
    lastPlayedDate: null,
  );
  @override
  Future<void> saveMatch(
    MatchRecord match,
    List<MatchAnswer> answers,
    Player updatedPlayer, {
    required bool isSignedIn,
  }) async {
    writes++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'real question, lifelines, rotation and completion save exactly once',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({SettingKeys.voiceAnswers: true});
      final settings = SettingsRepository(
        await SharedPreferences.getInstance(),
      );
      final auth = TestAuth();
      when(() => auth.player).thenReturn(PlayerProfile.guest());
      final home = TestHome();
      when(home.load).thenAnswer((_) async {});
      final profile = TestProfile();
      when(profile.load).thenAnswer((_) async {});
      final matches = TestMatches();
      QuizResult? result;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SettingsRepository>.value(value: settings),
            ChangeNotifierProvider<AuthViewModel>.value(value: auth),
            Provider<MatchRepository>.value(value: matches),
            Provider<ChallengeRepository>.value(
              value: ChallengeRepository(seed: []),
            ),
            Provider<QuizQuestionRepository>.value(
              value: QuizQuestionRepository(TestApi()),
            ),
            Provider<SpeechService>.value(value: TestSpeech()),
            ChangeNotifierProvider<HomeViewModel>.value(value: home),
            ChangeNotifierProvider<ProfileViewModel>.value(value: profile),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: QuizScreen(
              config: QuizConfig(
                mode: QuizMode.solo,
                category: category,
                amount: 5,
                questions: List.filled(5, question),
              ),
              onResults: (value) => result = value,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Red planet?'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Quiz paused'), findsOneWidget);
      await tester.tap(find.byTooltip('Resume'));
      await tester.pump();
      await tester.ensureVisible(find.text('50/50'));
      await tester.tap(find.text('50/50'));
      await tester.pump();
      expect(find.text('Removed by 50/50'), findsNWidgets(2));
      await tester.ensureVisible(find.byTooltip('Answer by voice'));
      await tester.tap(find.byTooltip('Answer by voice'));
      await tester.pump();
      tester.view.physicalSize = const Size(1000, 700);
      await tester.pump();
      expect(find.textContaining('Correct!'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        final action = find.text(i == 4 ? 'Finish' : 'Next question');
        if (i == 0) {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump(const Duration(seconds: 3));
          expect(find.text('Quiz paused'), findsOneWidget);
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump();
          expect(find.textContaining('Correct!'), findsOneWidget);
        }
        if (i == 0 || i == 4) {
          await tester.pump(const Duration(seconds: 2));
        } else {
          await tester.ensureVisible(action);
          await tester.tap(action);
        }
        await tester.pump();
        await tester.pump();
        if (i < 4) {
          await tester.ensureVisible(find.text('Mars'));
          await tester.tap(find.text('Mars'));
          await tester.pump();
        }
      }
      expect(result, isNotNull);
      expect(result!.players.single.correct, 5);
      expect(matches.writes, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
