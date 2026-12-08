import '../quiz_config.dart';

// Fixed presentation fixtures, deliberately separate from real match storage.
class PreviewAnswer {
  const PreviewAnswer(
    this.questionText,
    this.chosenAnswer,
    this.correctAnswer, {
    this.isSkipped = false,
  });
  final String questionText;
  final String? chosenAnswer;
  final String correctAnswer;
  final bool isSkipped;
  bool get isCorrect => !isSkipped && chosenAnswer == correctAnswer;
  int get points => isCorrect ? 200 : 0;
  int get timeTakenMs => 9000;
}

class PlayerResult {
  const PlayerResult({required this.name, this.correct = 3});
  final String name;
  int get score => correct * 200;
  final int correct;
  int get total => 5;
  int get durationMs => 45000;
  int get bestStreak => correct;
  int get incorrect => 4 - correct;
  int get skipped => 1;
  double get accuracy => correct / total;
  List<PreviewAnswer> get answers => [
    PreviewAnswer('Which planet is known as the Red Planet?', 'Mars', 'Mars'),
    PreviewAnswer(
      'What is the largest ocean?',
      correct >= 2 ? 'Pacific Ocean' : 'Atlantic Ocean',
      'Pacific Ocean',
    ),
    PreviewAnswer(
      'How many sides does a hexagon have?',
      correct >= 3 ? 'Six' : 'Five',
      'Six',
    ),
    PreviewAnswer('Which element has the symbol O?', 'Gold', 'Oxygen'),
    PreviewAnswer(
      'What is the capital of Japan?',
      null,
      'Tokyo',
      isSkipped: true,
    ),
  ];
}

class QuizResult {
  QuizResult.sample(this.config) : players = _samplePlayers(config);
  static List<PlayerResult> _samplePlayers(QuizConfig config) {
    final names = config.mode == QuizMode.passPlay
        ? config.playerNames
        : ['You'];
    return [
      for (var i = 0; i < names.length; i++)
        PlayerResult(name: names[i], correct: i < 3 ? 3 - i : 1),
    ];
  }

  final QuizConfig config;
  final List<PlayerResult> players;
  bool get isMultiplayer => players.length > 1;
}
