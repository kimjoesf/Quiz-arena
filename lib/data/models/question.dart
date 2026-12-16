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

  /// From an Open Trivia DB result requested with encode=url3986.
  /// Every text is URL-encoded (e.g. "What%20is..."), so it is decoded here.
  /// The correct answer is put at a position chosen from the question text,
  /// so it is not always the last option.
  factory Question.fromOtdb(
    Map<String, dynamic> json, {
    required String categoryId,
  }) {
    String decode(Object? value) => Uri.decodeComponent(value as String);
    final text = decode(json['question']);
    final correct = decode(json['correct_answer']);
    final options = [
      for (final wrong in json['incorrect_answers'] as List) decode(wrong),
    ];
    final correctIndex = text.length % (options.length + 1);
    options.insert(correctIndex, correct);
    return Question(
      id: '${categoryId}_${text.hashCode}',
      text: text,
      options: options,
      correctIndex: correctIndex,
      categoryId: categoryId,
      difficulty: decode(json['difficulty']),
    );
  }

  factory Question.fromJson(Map<String, dynamic> json) => Question(
    id: json['id'] as String,
    text: json['text'] as String,
    options: List<String>.from(json['options'] as List),
    correctIndex: json['correctIndex'] as int,
    categoryId: json['categoryId'] as String?,
    difficulty: json['difficulty'] as String?,
  );
}
