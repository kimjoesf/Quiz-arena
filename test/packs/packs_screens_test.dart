import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/main_packs_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A repository the test can make slow or failing.
class FakePackRepository implements PackRepository {
  final List<QuestionPack> saved = [];
  bool fails = false;

  /// While set, every call waits until it is completed.
  Completer<void>? gate;

  Future<void> _call() async {
    await gate?.future;
    if (fails) throw Exception('database error');
  }

  @override
  PackLocalDataSource get local => throw UnimplementedError();

  @override
  Future<List<QuestionPack>> getPacks(String creatorId) async {
    await _call();
    return [...saved];
  }

  @override
  Future<QuestionPack?> getPack(String id) async => null;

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

Future<void> start(WidgetTester tester, FakePackRepository repository) async {
  SharedPreferences.setMockInitialValues({'current_player_id': 'user1'});
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    PacksPreviewApp(repository: repository, settings: settings),
  );
}

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  late FakePackRepository repository;

  setUp(() => repository = FakePackRepository());

  testWidgets('shows a spinner while loading', (tester) async {
    repository.gate = Completer();
    await start(tester, repository);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No packs yet'), findsNothing);

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('No packs yet'), findsOneWidget);
  });

  testWidgets('shows an error with a working Retry button', (tester) async {
    repository
      ..saved.add(existing)
      ..fails = true;
    await start(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('Your packs could not be loaded.'), findsOneWidget);
    expect(find.text('New pack'), findsNothing);

    repository.fails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Capitals'), findsOneWidget);
  });

  testWidgets('saves a new pack with unique ids and the player id', (
    tester,
  ) async {
    await start(tester, repository);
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

    final pack = repository.saved.single;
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
    repository.saved.add(existing);
    await start(tester, repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'Capital cities');

    repository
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

    repository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Could not save the pack. Try again.'), findsOneWidget);
    expect(find.text('Capital cities'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(repository.saved.single.title, 'Capitals');
  });

  testWidgets('a failed delete or share says so', (tester) async {
    repository.saved.add(existing);
    await start(tester, repository);
    await tester.pumpAndSettle();
    repository.fails = true;

    await tester.tap(find.byTooltip('Share'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not share'), findsOneWidget);

    // Let the first message leave before the next one.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not delete'), findsOneWidget);
    expect(find.text('Capitals'), findsOneWidget);
  });
}
