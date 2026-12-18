import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/main_packs_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_pack_cloud.dart';

/// Local storage in memory, which the test can make slow or failing.
class FakeLocal implements PackLocalDataSource {
  final List<QuestionPack> saved = [];
  bool fails = false;

  /// While set, every call waits until it is completed.
  Completer<void>? gate;

  Future<void> _call() async {
    await gate?.future;
    if (fails) throw Exception('database error');
  }

  @override
  Database get db => throw UnimplementedError();

  @override
  Future<List<QuestionPack>> getPacks(String creatorId) async {
    await _call();
    return [...saved.where((p) => p.creatorId == creatorId)];
  }

  @override
  Future<List<QuestionPack>> getDownloadedPacks(String playerId) async {
    await _call();
    return [
      ...saved.where((p) => p.creatorId != playerId && p.status == 'published'),
    ];
  }

  @override
  Future<QuestionPack?> getPack(String id) async =>
      saved.where((p) => p.id == id).firstOrNull;

  @override
  Future<void> savePack(QuestionPack pack) async {
    await _call();
    saved.removeWhere((p) => p.id == pack.id);
    saved.add(pack);
  }

  @override
  Future<void> deletePack(String id) async {
    await _call();
    saved.removeWhere((p) => p.id == id);
  }
}

final existing = QuestionPack(
  id: 'p1',
  title: 'Capitals',
  description: 'Cities',
  creatorId: 'user1',
  status: 'draft',
  updatedAt: DateTime.utc(2026, 12, 10),
  questions: List.generate(
    5,
    (i) => Question(
      id: 'q$i',
      text: 'Question $i?',
      options: const ['A', 'B', 'C', 'D'],
      correctIndex: 0,
    ),
  ),
);

Future<void> start(
  WidgetTester tester,
  FakeLocal local, {
  FakePackCloud? cloud,
  String? userId = 'uid-1',
}) async {
  SharedPreferences.setMockInitialValues({'current_player_id': 'user1'});
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    PacksPreviewApp(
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
    final cloud = FakePackCloud()
      ..error = const NetworkException('No connection.');
    await start(tester, local, cloud: cloud);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();

    expect(
      find.text('"Capitals" was not shared. No connection.'),
      findsOneWidget,
    );
    expect(find.text('Draft'), findsOneWidget);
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
