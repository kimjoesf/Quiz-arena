import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:quiz_arena/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// The tables exactly as version 1 created them, already on users' phones.
// Do not update this when the app's schema changes.
const version1Schema = [
  '''CREATE TABLE players (
    id TEXT PRIMARY KEY,
    nickname TEXT NOT NULL,
    xp INTEGER NOT NULL DEFAULT 0,
    level INTEGER NOT NULL DEFAULT 1,
    current_streak INTEGER NOT NULL DEFAULT 0,
    longest_streak INTEGER NOT NULL DEFAULT 0,
    last_played_date TEXT
  )''',
  '''CREATE TABLE matches (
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
  )''',
  'CREATE INDEX idx_matches_player ON matches(player_id, played_at)',
  '''CREATE TABLE match_answers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
    question TEXT NOT NULL,
    chosen_answer TEXT,
    correct_answer TEXT NOT NULL,
    is_correct INTEGER NOT NULL,
    time_taken_ms INTEGER NOT NULL
  )''',
  'CREATE INDEX idx_answers_match ON match_answers(match_id)',
  '''CREATE TABLE pending_scores (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    match_id TEXT NOT NULL UNIQUE REFERENCES matches(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'pending',
    attempts INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  )''',
];

const oldTables = ['players', 'matches', 'match_answers', 'pending_scores'];

const pack = {
  'id': 'pack1',
  'title': 'Capitals',
  'description': 'Cities',
  'creator_id': 'user1',
  'status': 'draft',
  'updated_at': '2026-12-16T10:00:00.000Z',
};

Map<String, Object?> question(String id, {String packId = 'pack1'}) => {
  'id': id,
  'pack_id': packId,
  'position': 0,
  'text': 'Capital of France?',
  'options': jsonEncode(['Paris', 'Rome', 'Oslo', 'Bern']),
  'correct_index': 0,
};

/// Opens a database file the same way AppDatabase does, minus encryption.
Future<Database> openApp(String path) => databaseFactoryFfi.openDatabase(
  path,
  options: OpenDatabaseOptions(
    version: AppDatabase.version,
    onConfigure: AppDatabase.configure,
    onCreate: AppDatabase.createTables,
    onUpgrade: AppDatabase.upgradeTables,
  ),
);

/// Creates a version 1 database with one row in each table, then closes it.
Future<void> createVersion1(String path) async {
  final db = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      onConfigure: AppDatabase.configure,
      onCreate: (db, _) async {
        for (final statement in version1Schema) {
          await db.execute(statement);
        }
      },
    ),
  );
  await db.insert('players', {'id': 'p1', 'nickname': 'Tester', 'xp': 50});
  await db.insert('matches', {
    'id': 'm1',
    'player_id': 'p1',
    'mode': 'solo',
    'category': 'Science',
    'difficulty': 'easy',
    'score': 100,
    'correct_count': 2,
    'question_count': 4,
    'duration_seconds': 30,
    'played_at': '2026-12-01T10:00:00.000',
  });
  await db.insert('match_answers', {
    'match_id': 'm1',
    'question': 'Q?',
    'correct_answer': 'A',
    'is_correct': 1,
    'time_taken_ms': 1000,
  });
  await db.insert('pending_scores', {
    'match_id': 'm1',
    'created_at': '2026-12-01T10:00:00.000',
  });
  await db.close();
}

/// Every table and index with its SQL, to compare two databases.
Future<List<Map<String, Object?>>> schema(Database db) => db.rawQuery(
  "SELECT type, name, sql FROM sqlite_master "
  "WHERE name != 'sqlite_sequence' ORDER BY type, name",
);

/// Spacing differs between the two copies of the SQL, so it is ignored.
List<String> normalised(List<Map<String, Object?>> rows) => [
  for (final row in rows)
    '${row['type']} ${row['name']} '
        '${(row['sql'] as String?)?.replaceAll(RegExp(r'\s+'), '')}',
];

void main() {
  late Directory folder;
  late String path;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('pack_db_test');
    path = join(folder.path, 'test.db');
  });

  tearDown(() => folder.delete(recursive: true));

  group('new database', () {
    late Database db;

    setUp(() async => db = await openApp(path));
    tearDown(() => db.close());

    test('has the pack tables and indexes at the latest version', () async {
      final names = [for (final row in await schema(db)) row['name']];

      expect(await db.getVersion(), AppDatabase.version);
      expect(
        names,
        containsAll([
          ...oldTables,
          'question_packs',
          'pack_questions',
          'idx_packs_creator',
          'idx_pack_questions_pack',
        ]),
      );
    });

    test('a question needs an existing pack', () async {
      await expectLater(
        db.insert('pack_questions', question('q1', packId: 'missing')),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('deleting a pack deletes only its own questions', () async {
      await db.insert('question_packs', pack);
      await db.insert('question_packs', {...pack, 'id': 'pack2'});
      await db.insert('pack_questions', question('q1'));
      // The same question id is allowed in another pack.
      await db.insert('pack_questions', question('q1', packId: 'pack2'));

      await db.delete('question_packs', where: 'id = ?', whereArgs: ['pack1']);

      final left = await db.query('pack_questions');
      expect(left.single['pack_id'], 'pack2');
    });

    test('a pack cannot hold the same question id twice', () async {
      await db.insert('question_packs', pack);
      await db.insert('pack_questions', question('q1'));

      await expectLater(
        db.insert('pack_questions', question('q1')),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('upgrade from version 1', () {
    test('keeps the existing data', () async {
      await createVersion1(path);
      var db = await databaseFactoryFfi.openDatabase(path);
      final before = {
        for (final table in oldTables) table: await db.query(table),
      };
      await db.close();

      db = await openApp(path);
      addTearDown(() => db.close());

      expect(await db.getVersion(), AppDatabase.version);
      for (final table in oldTables) {
        // Only the old columns: an upgrade may add new ones.
        final columns = before[table]!.first.keys.toList();
        expect(
          await db.query(table, columns: columns),
          before[table],
          reason: table,
        );
        expect(before[table], hasLength(1), reason: table);
      }
    });

    test('adds working pack tables, same as a new database', () async {
      await createVersion1(path);
      final upgraded = await openApp(path);
      addTearDown(() => upgraded.close());
      final fresh = await openApp(join(folder.path, 'fresh.db'));
      addTearDown(() => fresh.close());

      expect(
        normalised(await schema(upgraded)),
        normalised(await schema(fresh)),
      );
      await upgraded.insert('question_packs', pack);
      await upgraded.insert('pack_questions', question('q1'));
      expect(await upgraded.query('pack_questions'), hasLength(1));
    });
  });
  test('upgrading version 3 keeps packs and adds the upload column', () async {
    // Version 3 is today's schema without the new column.
    var db = await openApp(path);
    await db.execute('ALTER TABLE question_packs DROP COLUMN upload_user_id');
    await db.insert('question_packs', pack);
    await db.insert('pack_questions', question('q1'));
    await db.setVersion(3);
    await db.close();

    db = await openApp(path);
    addTearDown(() => db.close());

    final row = (await db.query('question_packs')).single;
    expect(row, {...pack, 'upload_user_id': null});
    expect(await db.query('pack_questions'), hasLength(1));
  });

  test('a version 2 database with only categories also gets packs', () async {
    // The other version 2: the categories cache instead of the pack tables.
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: AppDatabase.configure,
        onCreate: (db, _) async {
          for (final statement in version1Schema) {
            await db.execute(statement);
          }
          await db.execute(
            'CREATE TABLE categories (id TEXT PRIMARY KEY, name TEXT NOT NULL)',
          );
        },
      ),
    );
    await old.insert('categories', {'id': '9', 'name': 'General'});
    await old.close();

    final db = await openApp(path);
    addTearDown(() => db.close());

    expect(await db.getVersion(), AppDatabase.version);
    expect(await db.query('categories'), hasLength(1));
    await db.insert('question_packs', pack);
    expect(await db.query('question_packs'), hasLength(1));
  });
}
