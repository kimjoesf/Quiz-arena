// A single multiple-choice question, used by quizzes and by question packs.
class Question {
  final String id;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String? categoryId;
  final String? difficulty;

  const Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.categoryId,
    this.difficulty,
  });
}
