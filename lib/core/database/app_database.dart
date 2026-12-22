import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

/// Opens the local SQLite database and creates its tables.
class AppDatabase {
  /// Version 1 had Member 5's tables. Version 2 added either the categories
  /// cache or the question packs (two branches both used 2). Version 3 has
  /// both. Version 4 added either pending_scores.last_error or
  /// question_packs.upload_user_id (two branches both used 4). Version 5 has
  /// both. Version 6 added the offline question cache.
  static const version = 6;

  /// Opens the encrypted database file (creates it the first time).
  static Future<Database> open() async {
    final path = join(await getDatabasesPath(), 'quiz_arena.db');
    return openDatabase(
      path,
      password: await _getKey(),
      version: version,
      onConfigure: configure,
      onCreate: createTables,
      onUpgrade: upgradeTables,
    );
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

  /// Creates every table of a new database.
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
        created_at TEXT NOT NULL,
        last_error TEXT
      )''');

    await _createCategories(db);
    await _createPackTables(db);
    await _addUploadUser(db);
    await _createCachedQuestions(db);
  }

  /// Brings an older database up to date without touching its data.
  /// A version 2 database has only one of the two new table groups, so
  /// both are created "if not exists".
  static Future<void> upgradeTables(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 3) {
      await _createCategories(db);
      await _createPackTables(db);
    }
    if (oldVersion < 5) {
      await _addColumnIfMissing(db, 'pending_scores', 'last_error');
      await _addUploadUser(db);
    }
    if (oldVersion < 6) await _createCachedQuestions(db);
  }

  /// Who asked to share a waiting pack, so a retry never uploads it from
  /// another account. Existing rows just get an empty value.
  static Future<void> _addUploadUser(Database db) =>
      _addColumnIfMissing(db, 'question_packs', 'upload_user_id');

  /// Adds a nullable TEXT column unless the table already has it.
  static Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    if (columns.any((c) => c['name'] == column)) return;
    await db.execute('ALTER TABLE $table ADD COLUMN $column TEXT');
  }

  /// Cache of the API's category list, so Game Setup works offline.
  static Future<void> _createCategories(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )''');
  }

  /// Cache of API questions, so games can be played offline. options holds
  /// the four answers as a JSON list.
  static Future<void> _createCachedQuestions(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_questions (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        used INTEGER NOT NULL DEFAULT 0,
        fetched_at TEXT NOT NULL
      )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cached_questions_category '
      'ON cached_questions(category_id, difficulty)',
    );
  }

  /// Creates Member 3's tables for question packs.
  static Future<void> _createPackTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS question_packs (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        creator_id TEXT NOT NULL,
        status TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_packs_creator '
      'ON question_packs(creator_id, updated_at)',
    );

    // options holds the four answers as a JSON list. position keeps the
    // questions in order. A question id only has to be unique in its pack.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pack_questions (
        id TEXT NOT NULL,
        pack_id TEXT NOT NULL
          REFERENCES question_packs(id) ON DELETE CASCADE,
        position INTEGER NOT NULL,
        text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        category_id TEXT,
        difficulty TEXT,
        PRIMARY KEY (pack_id, id)
      )''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pack_questions_pack '
      'ON pack_questions(pack_id, position)',
    );
  }
}
