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
  QuizResult({required this.config, required List<PlayerResult> players})
    : players = List.unmodifiable(players);
  final QuizConfig config;
  final List<PlayerResult> players;
  bool get isMultiplayer => players.length > 1;
}
