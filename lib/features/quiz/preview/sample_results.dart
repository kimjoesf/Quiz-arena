import '../quiz_config.dart';

// Fixed presentation fixtures, deliberately separate from real match storage.
class PreviewAnswer {
  const PreviewAnswer(this.questionText, this.chosenAnswer, this.correctAnswer, {this.isSkipped = false});
  final String questionText;
  final String? chosenAnswer;
  final String correctAnswer;
  final bool isSkipped;
  bool get isCorrect => !isSkipped && chosenAnswer == correctAnswer;
  int get points => isCorrect ? 200 : 0;
  int get timeTakenMs => 9000;
}

class PlayerResult {
  const PlayerResult({required this.name, this.score = 600, this.correct = 3});
  final String name;
  final int score;
  final int correct;
  int get total => 5;
  int get durationMs => 45000;
  int get bestStreak => 3;
  int get incorrect => 1;
  int get skipped => 1;
  double get accuracy => correct / total;
  List<PreviewAnswer> get answers => const [
    PreviewAnswer('Which planet is known as the Red Planet?', 'Mars', 'Mars'),
    PreviewAnswer('What is the largest ocean?', 'Pacific Ocean', 'Pacific Ocean'),
    PreviewAnswer('How many sides does a hexagon have?', 'Six', 'Six'),
    PreviewAnswer('Which element has the symbol O?', 'Gold', 'Oxygen'),
    PreviewAnswer('What is the capital of Japan?', null, 'Tokyo', isSkipped: true),
  ];
}

class QuizResult {
  QuizResult.sample(this.config) : players = [
    for (final name in config.mode == QuizMode.passPlay ? config.playerNames : ['You'])
      PlayerResult(name: name),
  ];
  final QuizConfig config;
  final List<PlayerResult> players;
  bool get isMultiplayer => players.length > 1;
  String? get saveError => null;
}
