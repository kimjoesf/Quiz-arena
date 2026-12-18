import '../../data/models/category.dart';
import '../../data/models/question.dart';

enum QuizMode { solo, daily, passPlay, pack, challenge }

extension QuizCategoryName on Category {
  String get shortName => name;
}

class QuizConfig {
  const QuizConfig({
    required this.mode,
    required this.category,
    this.difficulty = 'medium',
    this.amount = 10,
    this.playerNames = const [],
    this.opponent = '',
    this.questions = const [],
    this.packId,
    this.challengeId,
    this.dailyDate,
  });
  final QuizMode mode;
  final Category category;
  final String difficulty;
  final int amount;
  final List<String> playerNames;
  final String opponent;
  final List<Question> questions;
  final String? packId;
  final String? challengeId;
  final DateTime? dailyDate;
  String get categoryName => category.shortName;
}
