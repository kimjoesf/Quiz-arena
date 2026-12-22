import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../datasources/otdb_api.dart';
import '../datasources/question_local_data_source.dart';
import '../models/question.dart';

// Gives gameplay its questions, so Dio and SQLite stay out of the quiz screen.
// Online: loads from Open Trivia DB and saves a copy in SQLite.
// Offline: plays from the saved copy of that category and difficulty, without
// repeating a question until all of them have been played offline.
class QuizQuestionRepository {
  QuizQuestionRepository(this.api, [this.local]);
  final OtdbApi api;

  /// Null means nothing is cached (used by tests of the online path).
  final QuestionLocalDataSource? local;

  Future<List<Question>> load({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) async {
    if (amount < 5 || amount > 50) {
      throw const AppException('Choose 5-50 questions.');
    }
    final List<Question> questions;
    try {
      questions = await api.fetchQuestions(
        categoryId: categoryId,
        difficulty: difficulty,
        amount: amount,
      );
    } on NetworkException {
      return _loadCached(categoryId, difficulty, amount);
    }
    if (questions.length != amount) {
      throw const AppException('Not enough questions. Try a smaller quiz.');
    }
    validate(questions);
    await _cache(questions, categoryId, difficulty);
    return List.unmodifiable(questions);
  }

  // A full or broken cache must not stop a game that already has questions.
  Future<void> _cache(
    List<Question> questions,
    String categoryId,
    String difficulty,
  ) async {
    try {
      await local?.saveAll(
        questions,
        categoryId: categoryId,
        difficulty: difficulty,
      );
    } catch (error) {
      debugPrint('Could not cache questions: $error');
    }
  }

  Future<List<Question>> _loadCached(
    String categoryId,
    String difficulty,
    int amount,
  ) async {
    final cached =
        await local?.takeForGame(
          categoryId: categoryId,
          difficulty: difficulty,
          amount: amount,
        ) ??
        const [];
    if (cached.length < amount) {
      throw NoQuestionsException(
        'You are offline and only ${cached.length} of $amount questions are '
        'saved for this category and difficulty. Connect to the internet or '
        'choose a smaller quiz.',
      );
    }
    return List.unmodifiable(cached);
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
