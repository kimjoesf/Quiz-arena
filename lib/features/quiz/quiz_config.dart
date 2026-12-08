// UI-only configuration. Repository-backed models belong to later milestones.
enum QuizMode { solo, daily, passPlay, pack, challenge }

class PreviewCategory {
  const PreviewCategory(this.id, this.shortName);
  final String id;
  final String shortName;
  String get name => shortName;
}

class QuizConfig {
  const QuizConfig({
    required this.mode,
    required this.category,
    this.difficulty = 'medium',
    this.amount = 10,
    this.playerNames = const [],
    this.opponent = '',
  });
  final QuizMode mode;
  final PreviewCategory category;
  final String difficulty;
  final int amount;
  final List<String> playerNames;
  final String opponent;
  String get categoryName => category.shortName;
}
