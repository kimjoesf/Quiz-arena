import '../../data/models/category.dart';
import '../../data/models/question.dart';
import '../../data/models/question_pack.dart';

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
  factory QuizConfig.fromPack(QuestionPack pack) => QuizConfig(
    mode: QuizMode.pack,
    category: Category(id: 'pack', name: pack.title),
    difficulty: 'custom',
    amount: pack.questions.length,
    packId: pack.id,
    questions: List.unmodifiable(pack.questions),
  );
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
