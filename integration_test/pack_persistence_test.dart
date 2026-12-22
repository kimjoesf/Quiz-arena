import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:quiz_arena/app.dart';
import 'package:quiz_arena/core/app_dependencies.dart';
import 'package:quiz_arena/core/database/app_database.dart';

// Runs the real app with its real database. Needs a phone or an emulator:
//   flutter test integration_test/pack_persistence_test.dart -d <device id>
// Note that Flutter uninstalls the app from the device afterwards.

/// Waits until [finder] shows up. The splash screen and the database are
/// slower than a single frame.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 300; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out waiting for $finder');
}

/// Closes the keyboard first: on a small screen it scrolls the page back to the
/// focused field, which leaves the button off screen.
Future<void> tap(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String label, int index, String text) =>
    tester.enterText(find.widgetWithText(TextField, label).at(index), text);

/// Starts the app like main() does and goes to "My packs".
Future<void> openMyPacks(WidgetTester tester) async {
  await tester.pumpWidget(QuizArenaApp(deps: await AppDependencies.create()));

  final guest = find.text('Continue as guest');
  final packs = find.text('Custom pack');
  await waitFor(
    tester,
    find.byWidgetPredicate(
      (w) =>
          w is Text &&
          (w.data == 'Continue as guest' || w.data == 'Custom pack'),
    ),
  );
  if (guest.evaluate().isNotEmpty) {
    await tap(tester, guest);
    await waitFor(tester, packs);
  }
  await tap(tester, packs);
  await waitFor(tester, find.text('My packs'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a saved pack is still there after a restart', (tester) async {
    final title = 'Restart test ${DateTime.now().millisecondsSinceEpoch}';
    addTearDown(() async {
      final db = await AppDatabase.open();
      await db.delete('question_packs', where: 'title = ?', whereArgs: [title]);
    });

    await openMyPacks(tester);
    final create = find.text('Create a pack');
    await tap(
      tester,
      create.evaluate().isNotEmpty ? create : find.text('New pack'),
    );

    await type(tester, 'Title', 0, title);
    await type(tester, 'Description', 0, 'Made by the integration test');
    for (var i = 0; i < 4; i++) {
      await tap(tester, find.text('Add question'));
    }
    for (var i = 0; i < 5; i++) {
      await type(tester, 'Question text', i, 'Question $i?');
      for (final letter in ['A', 'B', 'C', 'D']) {
        await type(tester, 'Option $letter', i, '$letter$i');
      }
      await tap(
        tester,
        find.descendant(
          of: find.byType(SegmentedButton<int>).at(i),
          matching: find.text('A'),
        ),
      );
    }
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.text(title));

    // Restart: drop the whole app and close the database, so the next start
    // can only get the pack from the file.
    await tester.pumpWidget(const SizedBox());
    await (await AppDatabase.open()).close();
    await openMyPacks(tester);

    await waitFor(tester, find.text(title));
    expect(find.text(title), findsOneWidget);
  });
}
