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

  // Includes 'id' so the question can be stored as its own Firestore document.
  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'options': options,
    'correctIndex': correctIndex,
    'categoryId': categoryId,
    'difficulty': difficulty,
  };

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    text: json['text'] as String,
    options: List<String>.from(json['options'] as List),
    correctIndex: json['correctIndex'] as int,
    categoryId: json['categoryId'] as String?,
    difficulty: json['difficulty'] as String?,
  );
}
