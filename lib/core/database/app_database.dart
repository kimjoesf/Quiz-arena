import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

/// Opens the local SQLite database and creates Member 5's tables.
class AppDatabase {
  /// Opens the encrypted database file (creates it the first time).
  static Future<Database> open() async {
    final path = join(await getDatabasesPath(), 'quiz_arena.db');
    return openDatabase(
      path,
      password: await _getKey(),
      version: 2,
      onConfigure: configure,
      onCreate: createTables,
      onUpgrade: upgrade,
    );
  }

  /// Version 2 added the categories cache. Phones that already have
  /// version 1 only get the new table; their games are kept.
  static Future<void> upgrade(Database db, int oldVersion, int _) async {
    if (oldVersion < 2) await _createCategories(db);
  }

  /// Returns the encryption key, creating a random one the first time.
  /// The key is kept in the phone's secure storage, never in the code.
  static Future<String> _getKey() async {
    const storage = FlutterSecureStorage();
    var key = await storage.read(key: 'db_key');
    if (key == null) {
      final random = Random.secure();
      key = List.generate(
        32,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      await storage.write(key: 'db_key', value: key);
    }
    return key;
  }

  /// Turns on foreign keys so related rows can't be left behind.
  static Future<void> configure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Creates Member 5's tables. (Member 3's tables will be added here later.)
  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE players (
        id TEXT PRIMARY KEY,
        nickname TEXT NOT NULL,
        xp INTEGER NOT NULL DEFAULT 0,
        level INTEGER NOT NULL DEFAULT 1,
        current_streak INTEGER NOT NULL DEFAULT 0,
        longest_streak INTEGER NOT NULL DEFAULT 0,
        last_played_date TEXT
      )''');

    await db.execute('''
      CREATE TABLE matches (
        id TEXT PRIMARY KEY,
        player_id TEXT NOT NULL REFERENCES players(id),
        mode TEXT NOT NULL,
        category TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        score INTEGER NOT NULL,
        correct_count INTEGER NOT NULL,
        question_count INTEGER NOT NULL,
        duration_seconds INTEGER NOT NULL,
        played_at TEXT NOT NULL
      )''');
    await db.execute(
      'CREATE INDEX idx_matches_player ON matches(player_id, played_at)',
    );

    await db.execute('''
      CREATE TABLE match_answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        question TEXT NOT NULL,
        chosen_answer TEXT,
        correct_answer TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        time_taken_ms INTEGER NOT NULL
      )''');
    await db.execute(
      'CREATE INDEX idx_answers_match ON match_answers(match_id)',
    );

    await db.execute('''
      CREATE TABLE pending_scores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id TEXT NOT NULL UNIQUE REFERENCES matches(id) ON DELETE CASCADE,
        status TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )''');

    await _createCategories(db);
  }

  /// Cache of the API's category list, so Game Setup works offline.
  static Future<void> _createCategories(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )''');
  }
}
