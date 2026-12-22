import '../../data/models/question.dart';
import 'quiz_config.dart';

class AnswerRecord {
  const AnswerRecord({
    required this.question,
    required this.selectedIndex,
    required this.timeTakenMs,
    required this.points,
    this.isSkipped = false,
    this.isTimeout = false,
  });
  final Question question;
  final int? selectedIndex;
  final int timeTakenMs;
  final int points;
  final bool isSkipped;
  final bool isTimeout;
  String get questionText => question.text;
  String get correctAnswer => question.options[question.correctIndex];
  String? get chosenAnswer =>
      selectedIndex == null ? null : question.options[selectedIndex!];
  String get reviewAnswer {
    if (isSkipped) return 'Skipped';
    if (isTimeout) return 'Timed out';
    return chosenAnswer ?? 'No answer';
  }

  bool get isCorrect => selectedIndex == question.correctIndex;
}

class PlayerResult {
  PlayerResult({
    required this.name,
    required List<AnswerRecord> answers,
    required this.bestStreak,
  }) : answers = List.unmodifiable(answers);
  final String name;
  final List<AnswerRecord> answers;
  final int bestStreak;
  static int compare(PlayerResult a, PlayerResult b) {
    final score = b.score.compareTo(a.score);
    if (score != 0) return score;
    final correct = b.correct.compareTo(a.correct);
    if (correct != 0) return correct;
    return a.durationMs.compareTo(b.durationMs);
  }

  int get score => answers.fold(0, (total, answer) => total + answer.points);
  int get correct => answers.where((a) => a.isCorrect).length;
  int get skipped => answers.where((a) => a.isSkipped).length;
  int get incorrect => total - correct - skipped;
  int get total => answers.length;
  int get durationMs =>
      answers.fold(0, (total, answer) => total + answer.timeTakenMs);
  double get accuracy => total == 0 ? 0 : correct / total;
}

class QuizResult {
  QuizResult({
    this.xpEarned,
    required this.config,
    required List<PlayerResult> players,
  }) : players = List.unmodifiable(players);
  final int? xpEarned;
  final QuizConfig config;
  final List<PlayerResult> players;
  int rankOf(PlayerResult player) =>
      1 +
      players.where((other) => PlayerResult.compare(other, player) < 0).length;

  bool get isMultiplayer => players.length > 1;
}
