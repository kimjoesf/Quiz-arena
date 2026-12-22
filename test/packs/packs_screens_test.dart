import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_pack_cloud.dart';
import 'pack_test_app.dart';

Future<void> start(
  WidgetTester tester,
  FakeLocal local, {
  FakePackCloud? cloud,
  String? userId = 'uid-1',
}) async {
  SharedPreferences.setMockInitialValues({'current_player_id': 'user1'});
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    PacksTestApp(
      repository: PackRepository(
        local,
        cloud: cloud ?? FakePackCloud(),
        signedInUserId: () => userId,
      ),
      settings: settings,
    ),
  );
}

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  late FakeLocal local;

  setUp(() => local = FakeLocal());

  testWidgets('shows a spinner while loading', (tester) async {
    local.gate = Completer();
    await start(tester, local);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No packs yet'), findsNothing);

    local.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('No packs yet'), findsOneWidget);
  });

  testWidgets('shows an error with a working Retry button', (tester) async {
    local
      ..saved.add(existing)
      ..fails = true;
    await start(tester, local);
    await tester.pumpAndSettle();

    expect(find.text('Your packs could not be loaded.'), findsOneWidget);
    expect(find.text('New pack'), findsNothing);

    local.fails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Capitals'), findsOneWidget);
  });

  testWidgets('saves a new pack with unique ids and the player id', (
    tester,
  ) async {
    await start(tester, local);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a pack'));
    await tester.pumpAndSettle();

    Future<void> fill(Finder finder, String text) async {
      await tester.ensureVisible(finder);
      await tester.enterText(finder, text);
    }

    Future<void> press(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await fill(field('Title'), 'Rivers');
    await fill(field('Description'), 'Long ones');
    for (var i = 1; i < 5; i++) {
      await press(find.text('Add question'));
    }
    for (var i = 0; i < 5; i++) {
      await fill(field('Question text').at(i), 'River $i?');
      for (final letter in ['A', 'B', 'C', 'D']) {
        await fill(field('Option $letter').at(i), '$letter$i');
      }
      await press(
        find.descendant(
          of: find.byType(SegmentedButton<int>).at(i),
          matching: find.text('A'),
        ),
      );
    }
    await press(find.text('Save'));

    final pack = local.saved.single;
    expect(pack.creatorId, 'user1');
    expect(pack.id, hasLength(36)); // a UUID
    expect({for (final q in pack.questions) q.id}, hasLength(5));
    // The editor closed and the list shows the new pack.
    expect(find.text('My packs'), findsOneWidget);
    expect(find.text('Edit pack'), findsNothing);
    expect(find.text('New pack'), findsOneWidget); // the list's button
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Rivers'), findsOneWidget);
  });

  testWidgets('a failed save keeps the editor and the typed text', (
    tester,
  ) async {
    local.saved.add(existing);
    await start(tester, local);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'Capital cities');

    local
      ..fails = true
      ..gate = Completer();
    await tester.tap(find.text('Save'));
    await tester.pump();

    // While saving: a spinner replaces Save, and Back does nothing.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Edit pack'), findsOneWidget);

    local.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Could not save the pack. Try again.'), findsOneWidget);
    expect(find.text('Capital cities'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(local.saved.single.title, 'Capitals');
  });

  testWidgets('a failed delete says so', (tester) async {
    local.saved.add(existing);
    await start(tester, local);
    await tester.pumpAndSettle();
    local.fails = true;

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not delete'), findsOneWidget);
    expect(find.text('Capitals'), findsOneWidget);
  });

  testWidgets('shows "shared" only after the upload has worked', (
    tester,
  ) async {
    local.saved.add(existing);
    final cloud = FakePackCloud()..gate = Completer();
    await start(tester, local, cloud: cloud);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('is now shared'), findsNothing);
    expect(find.text('Draft'), findsOneWidget);

    cloud.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('"Capitals" is now shared'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
  });

  testWidgets('says why a pack was not shared', (tester) async {
    local.saved.add(existing);
    final cloud = FakePackCloud()..error = const AppException('Not allowed.');
    await start(tester, local, cloud: cloud);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();

    expect(
      find.text('"Capitals" was not shared. Not allowed.'),
      findsOneWidget,
    );
    expect(find.text('Draft'), findsOneWidget);
  });

  testWidgets('shows "Waiting to upload" when there is no internet', (
    tester,
  ) async {
    local.saved.add(existing);
    final cloud = FakePackCloud()..error = const NetworkException();
    await start(tester, local, cloud: cloud);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();

    expect(find.text('Waiting to upload'), findsOneWidget);
    expect(
      find.text('"Capitals" will be shared when you are online'),
      findsOneWidget,
    );
  });

  testWidgets('asks the user to sign in before sharing', (tester) async {
    local.saved.add(existing);
    final cloud = FakePackCloud();
    await start(tester, local, cloud: cloud, userId: null);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sign in to share packs.'), findsOneWidget);
    expect(cloud.packs, isEmpty);
  });

  testWidgets('downloads a shared pack and shows it when offline', (
    tester,
  ) async {
    final cloud = FakePackCloud()
      ..packs['r1'] = existing.copyWith(
        id: 'r1',
        title: 'Rivers',
        creatorId: 'someone',
        status: 'published',
      );
    await start(tester, local, cloud: cloud);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Shared packs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    expect(find.text('"Rivers" saved for offline use'), findsOneWidget);
    expect(find.text('Saved on this phone'), findsOneWidget);
    expect(find.text('Play pack'), findsOneWidget);
    expect(find.text('5 questions'), findsOneWidget);

    cloud.error = const NetworkException('No connection.');
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(find.text('No connection.'), findsOneWidget);
    expect(find.text('Rivers'), findsOneWidget);
    expect(find.text('5 questions'), findsOneWidget);
  });
}
