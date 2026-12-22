import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../models/question.dart';
import '../models/question_pack.dart';

/// The only class that writes SQL for question packs and their questions.
class PackLocalDataSource {
  final Database db;

  PackLocalDataSource(this.db);

  /// Returns this creator's packs with their questions, newest first.
  Future<List<QuestionPack>> getPacks(String creatorId) async {
    final rows = await db.query(
      'question_packs',
      where: 'creator_id = ?',
      whereArgs: [creatorId],
      orderBy: 'updated_at DESC',
    );
    return [for (final row in rows) await _toPack(row)];
  }

  /// Returns published packs made by someone else, kept for offline use.
  Future<List<QuestionPack>> getDownloadedPacks(String currentPlayerId) async {
    final rows = await db.query(
      'question_packs',
      where: "creator_id != ? AND status = 'published'",
      whereArgs: [currentPlayerId],
      orderBy: 'updated_at DESC',
    );
    return [for (final row in rows) await _toPack(row)];
  }

  /// Returns the pack with this id and its questions, or null if not found.
  Future<QuestionPack?> getPack(String id) async {
    final rows = await db.query(
      'question_packs',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : _toPack(rows.first);
  }

  /// Returns the packs that [userId] shared while offline, oldest first.
  Future<List<QuestionPack>> getWaitingPacks(String userId) async {
    final rows = await db.query(
      'question_packs',
      where: "status = 'waiting' AND upload_user_id = ?",
      whereArgs: [userId],
      orderBy: 'updated_at',
    );
    return [for (final row in rows) await _toPack(row)];
  }

  /// Adds the pack, or updates it if it already exists, together with its
  /// questions in ONE transaction: either everything is saved or nothing is.
  /// [uploadUserId] is only given for a pack that waits to be uploaded.
  /// Leaving it out keeps the saved value, so editing does not lose it.
  Future<void> savePack(QuestionPack pack, {String? uploadUserId}) async {
    final row = {
      'id': pack.id,
      'title': pack.title,
      'description': pack.description,
      'creator_id': pack.creatorId,
      'status': pack.status,
      'updated_at': pack.updatedAt.toUtc().toIso8601String(),
      'upload_user_id': ?uploadUserId,
    };

    await db.transaction((txn) async {
      final updated = await txn.update(
        'question_packs',
        row,
        where: 'id = ?',
        whereArgs: [pack.id],
      );
      if (updated == 0) await txn.insert('question_packs', row);

      // Replacing all the questions covers edits, removals and new order.
      await txn.delete(
        'pack_questions',
        where: 'pack_id = ?',
        whereArgs: [pack.id],
      );
      for (var i = 0; i < pack.questions.length; i++) {
        final question = pack.questions[i];
        await txn.insert('pack_questions', {
          'id': question.id,
          'pack_id': pack.id,
          'position': i,
          'text': question.text,
          'options': jsonEncode(question.options),
          'correct_index': question.correctIndex,
          'category_id': question.categoryId,
          'difficulty': question.difficulty,
        });
      }
    });
  }

  /// Deletes the pack. The database deletes its questions too (cascade).
  Future<void> deletePack(String id) async {
    await db.delete('question_packs', where: 'id = ?', whereArgs: [id]);
  }

  /// Builds a pack from its row and loads its questions in saved order.
  Future<QuestionPack> _toPack(Map<String, Object?> row) async {
    final id = row['id'] as String;
    final questions = await db.query(
      'pack_questions',
      where: 'pack_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    return QuestionPack(
      id: id,
      title: row['title'] as String,
      description: row['description'] as String,
      creatorId: row['creator_id'] as String,
      status: row['status'] as String,
      updatedAt: DateTime.parse(row['updated_at'] as String),
      questions: [for (final question in questions) _toQuestion(question)],
    );
  }

  Question _toQuestion(Map<String, Object?> row) => Question(
    id: row['id'] as String,
    text: row['text'] as String,
    options: List<String>.from(jsonDecode(row['options'] as String) as List),
    correctIndex: row['correct_index'] as int,
    categoryId: row['category_id'] as String?,
    difficulty: row['difficulty'] as String?,
  );
}
