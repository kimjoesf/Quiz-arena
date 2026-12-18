import 'dart:math';

import '../data/models/question.dart';
import '../features/quiz/quiz_result.dart';
import 'game_rules.dart';
import 'scoring_service.dart';

enum GameState { setup, playing, finished }

// Pure rules for one run. No timers, widgets, API or database access.
class GameSession {
  GameSession(List<Question> questions, {this.rules = const GameRules()})
    : questions = List.unmodifiable(questions);
  final List<Question> questions;
  final GameRules rules;
  GameState state = GameState.setup;
  int index = 0;
  bool fiftyFiftyUsed = false;
  bool skipUsed = false;
  final Set<int> hiddenOptions = {};
  bool useFiftyFifty({Random? random}) {
    if (state != GameState.playing || isAnswered || fiftyFiftyUsed) {
      return false;
    }
    final wrong = [
      for (var i = 0; i < 4; i++)
        if (i != current.correctIndex) i,
    ];
    wrong.shuffle(random ?? Random());
    hiddenOptions.addAll(wrong.take(2));
    fiftyFiftyUsed = true;
    return true;
  }

  bool skip(Duration remaining) {
    if (skipUsed || !answer(null, remaining, skipped: true)) return false;
    skipUsed = true;
    return true;
  }

  int streak = 0;
  int bestStreak = 0;
  final List<AnswerRecord> _answers = [];
  List<AnswerRecord> get answers => List.unmodifiable(_answers);
  bool get isAnswered => _answers.length > index;
  Question get current => questions[index];
  int get score => _answers.fold(0, (total, a) => total + a.points);
  void start() {
    if (state != GameState.setup || questions.isEmpty) {
      throw StateError('Cannot start this game');
    }
    state = GameState.playing;
  }

  bool answer(
    int? selected,
    Duration remaining, {
    bool skipped = false,
    bool timeout = false,
  }) {
    if (state != GameState.playing || isAnswered) return false;
    if (selected != null &&
        (selected < 0 || selected >= current.options.length)) {
      return false;
    }
    if (selected != null && hiddenOptions.contains(selected)) return false;
    final correct = selected != null && selected == current.correctIndex;
    final safeRemaining = Duration(
      milliseconds: remaining.inMilliseconds.clamp(
        0,
        rules.questionTime.inMilliseconds,
      ),
    );
    final points = ScoringService.points(
      correct: correct,
      remaining: safeRemaining,
      streak: streak,
      rules: rules,
    );
    _answers.add(
      AnswerRecord(
        question: current,
        selectedIndex: selected,
        timeTakenMs:
            rules.questionTime.inMilliseconds - safeRemaining.inMilliseconds,
        points: points,
        isSkipped: skipped,
        isTimeout: timeout,
      ),
    );
    if (correct) {
      streak++;
      if (streak > bestStreak) bestStreak = streak;
    } else if (!skipped) {
      streak = 0;
    }
    return true;
  }

  void next() {
    if (state != GameState.playing || !isAnswered) return;
    if (index == questions.length - 1) {
      state = GameState.finished;
    } else {
      index++;
      hiddenOptions.clear();
    }
  }
}
