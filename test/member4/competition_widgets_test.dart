import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/leaderboard_repository.dart';
import 'package:quiz_arena/features/competition/challenge_detail_screen.dart';
import 'package:quiz_arena/features/competition/challenge_detail_view_model.dart';
import 'package:quiz_arena/features/competition/challenges_screen.dart';
import 'package:quiz_arena/features/competition/challenges_view_model.dart';
import 'package:quiz_arena/features/competition/leaderboard_view_model.dart';
import 'package:quiz_arena/features/competition/leaderboards_screen.dart';
import 'package:quiz_arena/data/mock/competition_mock_data.dart';

/// Wraps a screen the same way app.dart and the route builders do.
Widget _host({required Widget child, ThemeMode mode = ThemeMode.light}) {
  return MultiProvider(
    providers: [
      Provider.value(value: LeaderboardRepository()),
      Provider.value(value: ChallengeRepository()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      home: child,
    ),
  );
}

/// Sets the test surface to a phone or a tablet size (logical pixels).
void _setSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const _phone = Size(400, 800);
const _tablet = Size(1000, 700);

Widget _leaderboards() => ChangeNotifierProvider(
  create: (context) => LeaderboardViewModel(
    context.read<LeaderboardRepository>(),
    currentPlayerId: MockCompetitionData.currentPlayerId,
  )..load(),
  child: const LeaderboardsScreen(),
);

Widget _challenges() => ChangeNotifierProvider(
  create: (context) =>
      ChallengesViewModel(context.read<ChallengeRepository>())..load(),
  child: const ChallengesScreen(),
);

Widget _detail(String id) => ChangeNotifierProvider(
  create: (context) =>
      ChallengeDetailViewModel(context.read<ChallengeRepository>(), id)..load(),
  child: const ChallengeDetailScreen(),
);

void main() {
  group('LeaderboardsScreen', () {
    testWidgets('phone: shows the podium, segmented tabs and your rank', (
      tester,
    ) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _leaderboards()));
      await tester.pumpAndSettle();

      expect(find.text('Global'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Nour'), findsWidgets); // podium, first place
      expect(find.text('Your rank: #8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('weekly tab swaps the table', (tester) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _leaderboards()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();

      expect(find.text('Your rank: #2'), findsOneWidget);
    });

    testWidgets('tablet: podium and list sit side by side without errors', (
      tester,
    ) async {
      _setSize(tester, _tablet);
      await tester.pumpWidget(_host(child: _leaderboards()));
      await tester.pumpAndSettle();

      expect(find.byType(Row), findsWidgets);
      expect(find.text('Your rank: #8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark theme renders the same content', (tester) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(
        _host(child: _leaderboards(), mode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your rank: #8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ChallengesScreen', () {
    testWidgets('shows received challenges and the Received/Sent switch', (
      tester,
    ) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _challenges()));
      await tester.pumpAndSettle();

      expect(find.text('From Sara'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);

      await tester.tap(find.text('Sent'));
      await tester.pumpAndSettle();
      expect(find.text('To Youssef'), findsOneWidget);
      expect(find.text('From Sara'), findsNothing);
    });

    testWidgets('accept moves the challenge to Accepted', (tester) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _challenges()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
    });

    testWidgets(
      'challenge a friend sheet shows a validation error for a short nickname',
      (tester) async {
        _setSize(tester, _phone);
        await tester.pumpWidget(_host(child: _challenges()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Challenge a friend'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'ab');
        await tester.tap(find.text('Send challenge'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Nickname must be 3 to 15'), findsOneWidget);
      },
    );

    testWidgets(
      'tablet: selecting a challenge shows its detail beside the list',
      (tester) async {
        _setSize(tester, _tablet);
        await tester.pumpWidget(_host(child: _challenges()));
        await tester.pumpAndSettle();

        expect(
          find.text('Select a challenge to see the details.'),
          findsOneWidget,
        );

        await tester.tap(find.text('From Omar'));
        await tester.pumpAndSettle();

        expect(find.text('You win!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ChallengeDetailScreen', () {
    testWidgets('shows the head-to-head result and the question breakdown', (
      tester,
    ) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _detail('c4')));
      await tester.pumpAndSettle();

      expect(find.text('You win!'), findsOneWidget);
      expect(find.text('First completed attempt counts'), findsOneWidget);
      expect(find.text('Correct answer: Canberra'), findsOneWidget);
      expect(find.text('Question breakdown'), findsOneWidget);
    });

    testWidgets('a pending challenge explains that the result is not in yet', (
      tester,
    ) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _detail('c3')));
      await tester.pumpAndSettle();

      expect(find.text('Result not in yet'), findsOneWidget);
      expect(find.text('Waiting for Youssef to play.'), findsOneWidget);
    });

    testWidgets('an unknown challenge shows a friendly message', (
      tester,
    ) async {
      _setSize(tester, _phone);
      await tester.pumpWidget(_host(child: _detail('missing')));
      await tester.pumpAndSettle();

      expect(find.text('This challenge could not be found.'), findsOneWidget);
    });

    testWidgets('tablet dark theme renders summary and breakdown side by side', (
      tester,
    ) async {
      _setSize(tester, _tablet);
      await tester.pumpWidget(_host(child: _detail('c2'), mode: ThemeMode.dark));
      await tester.pumpAndSettle();

      expect(find.byType(Row), findsWidgets);
      expect(find.text('You win!'), findsOneWidget);
      expect(find.text('Question breakdown'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
