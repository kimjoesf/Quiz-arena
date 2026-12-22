import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../models/question.dart';

/// SQL for the `cached_questions` table: API questions kept for offline play.
class QuestionLocalDataSource {
  QuestionLocalDataSource(this.db);
  final Database db;

  /// Adds the questions under the category and difficulty they were asked
  /// for. Conflict strategy: IGNORE, so a question is never stored twice.
  Future<void> saveAll(
    List<Question> questions, {
    required String categoryId,
    required String difficulty,
  }) async {
    final fetchedAt = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      for (final question in questions) {
        await txn.insert('cached_questions', {
          'id': question.id,
          'category_id': categoryId,
          'difficulty': difficulty,
          'text': question.text,
          'options': jsonEncode(question.options),
          'correct_index': question.correctIndex,
          'fetched_at': fetchedAt,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  static const _sameKind = 'category_id = ? AND difficulty = ?';

  /// Every cached question of this category and difficulty.
  Future<List<Question>> getQuestions({
    required String categoryId,
    required String difficulty,
  }) async {
    final rows = await db.query(
      'cached_questions',
      where: _sameKind,
      whereArgs: [categoryId, difficulty],
    );
    return rows.map(_toQuestion).toList();
  }

  /// Picks [amount] questions for an offline game and marks them used.
  /// Unused ones come first. When they run out, the category starts again:
  /// everything is reset and the game is filled with other questions.
  /// If fewer than [amount] are saved at all, returns those and marks nothing.
  Future<List<Question>> takeForGame({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) => db.transaction((txn) async {
    final kind = [categoryId, difficulty];
    Future<List<Map<String, Object?>>> pick(String where, int limit) =>
        txn.query(
          'cached_questions',
          where: '$_sameKind $where',
          whereArgs: kind,
          orderBy: 'RANDOM()',
          limit: limit,
        );

    final rows = [...await pick('AND used = 0', amount)];
    if (rows.length < amount) {
      final saved = await pick('', amount);
      if (saved.length < amount) return saved.map(_toQuestion).toList();

      await txn.update(
        'cached_questions',
        {'used': 0},
        where: _sameKind,
        whereArgs: kind,
      );
      // Fill the game without repeating the questions already picked for it.
      final picked = {for (final row in rows) row['id']};
      final others = await pick('', amount);
      rows.addAll(
        others
            .where((row) => !picked.contains(row['id']))
            .take(amount - rows.length),
      );
    }

    for (final row in rows) {
      await txn.update(
        'cached_questions',
        {'used': 1},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
    return rows.map(_toQuestion).toList();
  });

  Question _toQuestion(Map<String, Object?> row) => Question(
    id: row['id'] as String,
    text: row['text'] as String,
    options: List<String>.from(jsonDecode(row['options'] as String) as List),
    correctIndex: row['correct_index'] as int,
    categoryId: row['category_id'] as String,
    difficulty: row['difficulty'] as String,
  );
}
