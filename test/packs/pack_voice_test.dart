import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/services/speech_service.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/domain/voice_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pack_test_app.dart';

/// A microphone and speaker the test controls.
class FakeSpeech extends SpeechService {
  String? heard;
  bool allowed = true;
  final List<String> said = [];

  @override
  Future<String?> listen() async => heard;

  @override
  Future<bool> get hasMicrophonePermission async => allowed;

  @override
  Future<bool> speak(String text) async {
    said.add(text);
    return true;
  }

  @override
  Future<void> stop() async {}
}

Future<FakeSpeech> start(WidgetTester tester, {bool switchesOn = true}) async {
  SharedPreferences.setMockInitialValues({
    'current_player_id': 'user1',
    SettingKeys.voiceAnswers: switchesOn,
    SettingKeys.readQuestionsAloud: switchesOn,
  });
  final speech = FakeSpeech();
  await tester.pumpWidget(
    PacksTestApp(
      repository: PackRepository(FakeLocal()..saved.add(existing)),
      settings: SettingsRepository(await SharedPreferences.getInstance()),
      speech: speech,
    ),
  );
  await tester.pumpAndSettle();
  return speech;
}

Future<void> say(WidgetTester tester, FakeSpeech speech, String? words) async {
  speech.heard = words;
  await tester.tap(find.byTooltip('Voice command'));
  await tester.pumpAndSettle();
}

void main() {
  group('parsing', () {
    const titles = ['Capitals', 'World Rivers', 'C++ Basics', 'Twins', 'Twins'];
    PackCommand? parse(String spoken) =>
        VoiceParser.matchPackCommand(spoken, titles);

    test('new pack and shared packs', () {
      expect(parse('New pack.')!.action, PackAction.newPack);
      expect(parse('  shared   packs ')!.action, PackAction.sharedPacks);
      expect(parse('shared pack')!.action, PackAction.sharedPacks);
    });

    test('open a pack by its name, ignoring case and punctuation', () {
      expect(parse('Open capitals'), (action: PackAction.open, index: 0));
      expect(parse('open world rivers!'), (action: PackAction.open, index: 1));
      expect(parse('open C basics'), (action: PackAction.open, index: 2));
    });

    test('the word "pack" may follow the name', () {
      expect(parse('open capitals pack')!.index, 0);
    });

    test('an unknown or repeated name picks no pack', () {
      expect(parse('open planets')!.index, isNull);
      expect(parse('open rivers')!.index, isNull);
      expect(parse('open twins')!.index, isNull);
    });

    test('anything else is not a command', () {
      expect(parse(''), isNull);
      expect(parse('open'), isNull);
      expect(parse('capitals'), isNull);
      expect(parse('delete capitals'), isNull);
      expect(parse('do not make a new pack'), isNull);
    });

    test('a pack called "New pack" can still be opened', () {
      expect(VoiceParser.matchPackCommand('open new pack', ['New pack']), (
        action: PackAction.open,
        index: 0,
      ));
    });
  });

  group('on My packs', () {
    testWidgets('no voice buttons while the switches are off', (tester) async {
      await start(tester, switchesOn: false);

      expect(find.byTooltip('Voice command'), findsNothing);
      expect(find.byTooltip('Read pack titles aloud'), findsNothing);
    });

    testWidgets('"new pack" opens an empty editor', (tester) async {
      final speech = await start(tester);

      await say(tester, speech, 'new pack');

      expect(find.widgetWithText(AppBar, 'New pack'), findsOneWidget);
      expect(find.text('Capitals'), findsNothing);
    });

    testWidgets('"open" with a name opens that pack', (tester) async {
      final speech = await start(tester);

      await say(tester, speech, 'open capitals');

      expect(find.widgetWithText(TextField, 'Capitals'), findsOneWidget);
    });

    testWidgets('a blocked microphone is explained', (tester) async {
      final speech = await start(tester);
      speech.allowed = false;

      await say(tester, speech, null);

      expect(find.textContaining('microphone is blocked'), findsOneWidget);
    });

    testWidgets('reads the pack titles aloud', (tester) async {
      final speech = await start(tester);

      await tester.tap(find.byTooltip('Read pack titles aloud'));
      await tester.pumpAndSettle();

      expect(speech.said, ['Your packs. Capitals.']);
    });
  });
}
