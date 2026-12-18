import '../datasources/otdb_api.dart';
import '../models/question.dart';
import '../../core/errors/app_exception.dart';

// Gameplay's small adapter to the team's configured API. Content caching can
// replace this dependency without putting Dio or SQLite into the quiz screen.
class QuizQuestionRepository {
  QuizQuestionRepository(this.api);
  final OtdbApi api;
  Future<List<Question>> load({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) async {
    if (amount < 5 || amount > 50) {
      throw const AppException('Choose 5-50 questions.');
    }
    final questions = await api.fetchQuestions(
      categoryId: categoryId,
      difficulty: difficulty,
      amount: amount,
    );
    if (questions.length != amount) {
      throw const AppException('Not enough questions. Try a smaller quiz.');
    }
    validate(questions);
    return List.unmodifiable(questions);
  }

  static void validate(List<Question> questions) {
    if (questions.isEmpty) {
      throw const AppException('There are no questions to play.');
    }
    for (final q in questions) {
      if (q.text.trim().isEmpty ||
          q.options.length != 4 ||
          q.options.any((o) => o.trim().isEmpty) ||
          q.options.map((o) => o.trim().toLowerCase()).toSet().length != 4 ||
          q.correctIndex < 0 ||
          q.correctIndex > 3) {
        throw const AppException(
          'A question is incomplete and cannot be played.',
        );
      }
    }
  }
}
