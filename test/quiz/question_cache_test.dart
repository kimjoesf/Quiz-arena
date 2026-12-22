import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/database/app_database.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/otdb_api.dart';
import 'package:quiz_arena/data/datasources/question_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/quiz_question_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// An API that answers from a list, or fails with [error].
class FakeApi extends OtdbApi {
  FakeApi() : super(Dio());
  List<Question> response = [];
  AppException? error;

  @override
  Future<List<Question>> fetchQuestions({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) async {
    if (error != null) throw error!;
    return response;
  }
}

List<Question> questions(int count, {int from = 0}) => [
  for (var i = from; i < from + count; i++)
    Question(
      id: '9_$i',
      text: 'Question $i?',
      options: const ['A', 'B', 'C', 'D'],
      correctIndex: 2,
    ),
];

Matcher tooFew(int saved) => throwsA(
  isA<NoQuestionsException>().having(
    (e) => e.message,
    'message',
    contains('only $saved of 5'),
  ),
);

void main() {
  late Database db;
  late QuestionLocalDataSource local;
  late FakeApi api;
  late QuizQuestionRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppDatabase.version,
        singleInstance: false,
        onConfigure: AppDatabase.configure,
        onCreate: AppDatabase.createTables,
      ),
    );
    local = QuestionLocalDataSource(db);
    api = FakeApi();
    repository = QuizQuestionRepository(api, local);
  });

  tearDown(() => db.close());

  Future<void> save(
    List<Question> list, {
    String categoryId = '9',
    String difficulty = 'easy',
  }) => local.saveAll(list, categoryId: categoryId, difficulty: difficulty);

  Future<List<Question>> load() =>
      repository.load(categoryId: '9', difficulty: 'easy', amount: 5);

  Future<List<Question>> cached() =>
      local.getQuestions(categoryId: '9', difficulty: 'easy');

  group('saving', () {
    test('reads back every field', () async {
      await save(questions(1));

      final question = (await cached()).single;
      expect(question.id, '9_0');
      expect(question.text, 'Question 0?');
      expect(question.options, ['A', 'B', 'C', 'D']);
      expect(question.correctIndex, 2);
      expect(question.categoryId, '9');
      expect(question.difficulty, 'easy');
      final row = (await db.query('cached_questions')).single;
      expect(row['used'], 0);
      expect(DateTime.parse(row['fetched_at'] as String).isUtc, isTrue);
    });

    test('a question saved twice is stored once', () async {
      await save(questions(3));
      await db.update('cached_questions', {'used': 1});

      await save(questions(5));

      expect(await cached(), hasLength(5));
      // Saving again does not reset the ones already there.
      final used = await db.query('cached_questions', where: 'used = 1');
      expect(used, hasLength(3));
    });

    test('keeps categories and difficulties apart', () async {
      await save(questions(2));
      await save(questions(2, from: 10), categoryId: '17');
      await save(questions(2, from: 20), difficulty: 'hard');

      expect([for (final q in await cached()) q.id]..sort(), ['9_0', '9_1']);
    });
  });

  group('repository', () {
    test('saves what it loads online', () async {
      api.response = questions(5);

      await load();

      expect(await cached(), hasLength(5));
    });

    test('plays saved questions when offline', () async {
      api.response = questions(5);
      await load();
      api.error = const NetworkException();

      final offline = await load();

      expect([for (final q in offline) q.id]..sort(), [
        for (final q in questions(5)) q.id,
      ]);
    });

    test('says when too few are saved', () async {
      await save(questions(4));
      await save(questions(9, from: 10), categoryId: '17');
      api.error = const NetworkException();

      await expectLater(load(), tooFew(4));
    });

    test('says when nothing is saved', () async {
      api.error = const NetworkException();

      await expectLater(load(), tooFew(0));
    });

    test('other errors do not use the saved questions', () async {
      await save(questions(5));
      api.error = const ServerException();

      await expectLater(load(), throwsA(isA<ServerException>()));
    });
  });

  group('repeat prevention', () {
    setUp(() => api.error = const NetworkException());

    Future<Set<String>> playOffline() async {
      final game = await load();
      final ids = {for (final q in game) q.id};
      expect(ids, hasLength(5), reason: 'no question twice in one game');
      return ids;
    }

    Future<Set<String>> usedIds({String categoryId = '9'}) async => {
      for (final row in await db.query(
        'cached_questions',
        where: 'used = 1 AND category_id = ?',
        whereArgs: [categoryId],
      ))
        row['id'] as String,
    };

    test('marks the played questions as used', () async {
      await save(questions(12));

      final game = await playOffline();

      expect(await usedIds(), game);
    });

    test('no repeats until all are used', () async {
      await save(questions(15));

      final played = [
        ...await playOffline(),
        ...await playOffline(),
        ...await playOffline(),
      ];

      expect(played.toSet(), hasLength(15));
    });

    test('starts again after all are used', () async {
      await save(questions(10));
      await playOffline();
      await playOffline();

      final third = await playOffline();

      // Only the new round's questions are marked now.
      expect(await usedIds(), third);
      final fourth = await playOffline();
      expect(third.intersection(fourth), isEmpty);
    });

    test('with too few unused, plays those first and then resets', () async {
      await save(questions(7));
      final first = await playOffline();
      final left = {for (final q in questions(7)) q.id}.difference(first);

      final second = await playOffline();

      expect(second, containsAll(left));
      // The new round counts everything in this game.
      expect(await usedIds(), second);
    });

    test('too few saved throws and marks nothing', () async {
      await save(questions(4));

      await expectLater(load(), tooFew(4));

      expect(await usedIds(), isEmpty);
    });

    test('a reset leaves other categories alone', () async {
      await save(questions(5));
      await save(questions(5, from: 10), categoryId: '17');
      await db.update('cached_questions', {'used': 1});

      await playOffline();

      expect(await usedIds(categoryId: '17'), hasLength(5));
    });

    test('playing online marks nothing', () async {
      api
        ..error = null
        ..response = questions(5);

      await load();

      expect(await usedIds(), isEmpty);
    });
  });

  test('upgrading from version 5 adds the cache and keeps data', () async {
    final folder = await databaseFactoryFfi.getDatabasesPath();
    final path = '$folder/question_cache_upgrade.db';
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    Future<Database> open() => databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppDatabase.version,
        onCreate: AppDatabase.createTables,
        onUpgrade: AppDatabase.upgradeTables,
      ),
    );
    // Version 5 is today's schema without the cache.
    var old = await open();
    await old.execute('DROP TABLE cached_questions');
    await old.insert('categories', {'id': '9', 'name': 'General'});
    await old.setVersion(5);
    await old.close();

    old = await open();
    addTearDown(old.close);

    expect(await old.query('categories'), hasLength(1));
    expect(await old.query('cached_questions'), isEmpty);
    final indexes = await old.rawQuery('PRAGMA index_list(cached_questions)');
    expect(
      indexes.map((i) => i['name']),
      contains('idx_cached_questions_category'),
    );
  });
}
