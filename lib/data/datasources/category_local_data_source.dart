import 'package:sqflite_sqlcipher/sqflite.dart';

import '../models/category.dart';

/// SQL for the `categories` cache table.
class CategoryLocalDataSource {
  CategoryLocalDataSource(this.db);
  final Database db;

  Future<List<Category>> getAll() async {
    final rows = await db.query('categories', orderBy: 'name');
    return rows.map(Category.fromMap).toList();
  }

  /// Replaces the cached list with the newest one from the API.
  /// Conflict strategy: REPLACE (the API's version always wins).
  Future<void> saveAll(List<Category> categories) async {
    await db.transaction((txn) async {
      for (final category in categories) {
        await txn.insert(
          'categories',
          category.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
