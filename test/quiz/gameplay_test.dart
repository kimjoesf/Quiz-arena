import 'dart:async';

import 'package:quiz_arena/core/services/speech_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/otdb_api.dart';
import 'package:quiz_arena/data/models/category.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/quiz_question_repository.dart';
import 'package:quiz_arena/domain/game_rules.dart';
import 'package:quiz_arena/features/quiz/quiz_config.dart';
import 'package:quiz_arena/features/quiz/quiz_result.dart';
import 'package:quiz_arena/features/quiz/quiz_view_model.dart';

const question = Question(
  id: 'q',
  text: 'Red planet?',
  options: ['Mars', 'Venus', 'Earth', 'Saturn'],
  correctIndex: 0,
);
const category = Category(id: '17', name: 'Science');

class TestApi extends OtdbApi {
  TestApi() : super(Dio());
  List<Question> response = List.filled(5, question);
  @override
  Future<List<Question>> fetchQuestions({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) async => response;
}

class DelayedSpeech extends SpeechService {
  final reply = Completer<String?>();
  String? text;
  @override
  Future<String?> listen() => reply.future;
  @override
  Future<bool> speak(String message) async {
    text = message;
    return true;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  test('equal players share a rank and faster answers break a tie', () {
    PlayerResult player(String name, int ms) => PlayerResult(
      name: name,
      bestStreak: 0,
      answers: [
        AnswerRecord(
          question: question,
          selectedIndex: 1,
          timeTakenMs: ms,
          points: 0,
        ),
      ],
    );
    final players = [player('A', 900), player('B', 800), player('C', 800)]
      ..sort(PlayerResult.compare);
    final result = QuizResult(
      config: const QuizConfig(mode: QuizMode.passPlay, category: category),
      players: players,
    );
    expect(players.last.name, 'A');
    expect(players.map(result.rankOf), [1, 1, 3]);
  });
  test(
    'pause ignores late voice replies and read aloud skips removed options',
    () async {
      final speech = DelayedSpeech();
      final vm = QuizViewModel(
        config: const QuizConfig(
          mode: QuizMode.solo,
          category: category,
          amount: 5,
        ),
        questions: QuizQuestionRepository(TestApi()),
        speech: speech,
        readAloud: true,
      );
      addTearDown(vm.dispose);
      await vm.load();
      expect(speech.text, contains('Mars'));
      final listening = vm.answerByVoice();
      vm.pause();
      vm.resume();
      speech.reply.complete('A');
      await listening;
      expect(vm.session!.answers, isEmpty);
      expect(vm.listening, isFalse);
      vm.useFiftyFifty();
      await vm.readQuestion();
      for (final index in vm.session!.hiddenOptions) {
        expect(speech.text, isNot(contains(question.options[index])));
      }
    },
  );
  testWidgets('feedback waits while paused and manual next cancels the delay', (
    tester,
  ) async {
    final vm = QuizViewModel(
      config: const QuizConfig(
        mode: QuizMode.solo,
        category: category,
        amount: 5,
      ),
      questions: QuizQuestionRepository(TestApi()),
    );
    await vm.load();
    vm.skip();
    vm.pause();
    await tester.pump(const Duration(seconds: 2));
    expect(vm.session!.index, 0);
    vm.resume();
    await tester.pump(vm.rules.feedbackDelay);
    expect(vm.session!.index, 1);
    vm.answer(0);
    vm.next();
    await tester.pump(vm.rules.feedbackDelay);
    expect(vm.session!.index, 2);
    vm.dispose();
  });
  test('an answer after the deadline becomes a timeout even before the timer callback', () async {
    final vm = QuizViewModel(
      config: const QuizConfig(
        mode: QuizMode.solo,
        category: category,
        amount: 5,
      ),
      questions: QuizQuestionRepository(TestApi()),
      rules: const GameRules(questionTime: Duration(milliseconds: 10)),
    );
    addTearDown(vm.dispose);
    await vm.load();
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < 20) {
      /* Simulate a busy UI frame. */
    }
    vm.answer(0);
    expect(vm.session!.answers.single.isTimeout, true);
    expect(vm.session!.score, 0);
  });
  test(
    'repository rejects missing, malformed and insufficient questions',
    () async {
      final api = TestApi();
      final repository = QuizQuestionRepository(api);
      expect(
        await repository.load(categoryId: '17', difficulty: 'easy', amount: 5),
        hasLength(5),
      );
      api.response = [];
      await expectLater(
        repository.load(categoryId: '17', difficulty: 'easy', amount: 5),
        throwsA(isA<AppException>()),
      );
      expect(
        () => QuizQuestionRepository.validate([
          const Question(
            id: 'bad',
            text: 'bad',
            options: ['same', 'same'],
            correctIndex: 7,
          ),
        ]),
        throwsA(isA<AppException>()),
      );
    },
  );
  test('pause freezes time, resume times out once, next cannot restart an unanswered question', () async {
    final vm = QuizViewModel(
      config: const QuizConfig(
        mode: QuizMode.solo,
        category: category,
        amount: 5,
      ),
      questions: QuizQuestionRepository(TestApi()),
      rules: const GameRules(questionTime: Duration(milliseconds: 300)),
    );
    addTearDown(vm.dispose);
    await vm.load();
    vm.pause();
    final frozen = vm.remaining;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(vm.remaining, frozen);
    expect(vm.session!.answers, isEmpty);
    vm.resume();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(vm.session!.answers, hasLength(1));
    expect(vm.session!.answers.first.isTimeout, true);
    vm.answer(0);
    expect(vm.session!.answers, hasLength(1));
    vm.next();
    expect(vm.session!.index, 1);
    vm.next();
    expect(vm.session!.index, 1);
  });
  test(
    'pass and play uses the same questions and keeps separate runs',
    () async {
      final vm = QuizViewModel(
        config: const QuizConfig(
          mode: QuizMode.passPlay,
          category: category,
          playerNames: ['Ada', 'Grace'],
          amount: 5,
        ),
        questions: QuizQuestionRepository(TestApi()),
      );
      addTearDown(vm.dispose);
      await vm.load();
      final list = vm.session!.questions;
      expect(vm.handover, true);
      vm.ready();
      for (var i = 0; i < 5; i++) {
        vm.answer(0);
        vm.next();
      }
      expect(vm.result, isNull);
      expect(vm.playerName, 'Grace');
      expect(vm.handover, true);
      expect(vm.session!.questions, list);
      expect(vm.session!.answers, isEmpty);
      vm.ready();
      for (var i = 0; i < 5; i++) {
        vm.answer(1);
        vm.next();
      }
      expect(vm.result!.players, hasLength(2));
      expect(vm.result!.players.first.name, 'Ada');
      expect(vm.result!.players.last.correct, 0);
    },
  );
}
