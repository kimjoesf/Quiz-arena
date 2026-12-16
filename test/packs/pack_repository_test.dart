import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/database/app_database.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Question question(String id) => Question(
  id: id,
  text: 'Question $id?',
  options: const ['One', 'Two, with a comma', 'Three "quoted"', 'Four'],
  correctIndex: 2,
);

QuestionPack pack(
  String id, {
  String title = 'Capitals',
  String creatorId = 'user1',
  int day = 10,
  List<Question>? questions,
}) => QuestionPack(
  id: id,
  title: title,
  description: 'Cities of the world',
  creatorId: creatorId,
  status: 'draft',
  updatedAt: DateTime.utc(2026, 12, day, 9, 30),
  // These ids are not in alphabetical order, so order must come from the
  // saved position.
  questions: questions ?? [question('z'), question('a'), question('m')],
);

List<String> ids(QuestionPack pack) => [for (final q in pack.questions) q.id];

void main() {
  late Database db;
  late PackRepository repository;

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
    repository = PackRepository(PackLocalDataSource(db));
  });

  tearDown(() => db.close());

  test('reads back every field of a saved pack', () async {
    const detailed = Question(
      id: 'q1',
      text: 'Capital of France?',
      options: ['Paris', 'Rome', 'Oslo', 'Bern'],
      correctIndex: 0,
      categoryId: '22',
      difficulty: 'easy',
    );
    final saved = pack('p1', questions: [detailed, question('q2')]);
    await repository.savePack(saved);

    final loaded = (await repository.getPack('p1'))!;

    expect(loaded.toJson(), saved.toJson());
    expect(loaded.id, 'p1');
    expect(
      [for (final q in loaded.questions) q.toJson()],
      [for (final q in saved.questions) q.toJson()],
    );
  });

  test('keeps the question order', () async {
    await repository.savePack(pack('p1'));

    expect(ids((await repository.getPack('p1'))!), ['z', 'a', 'm']);
    expect(ids((await repository.getPacks('user1')).single), ['z', 'a', 'm']);
  });

  test('saving again replaces the pack and its questions', () async {
    await repository.savePack(pack('p1'));
    await repository.savePack(
      pack(
        'p1',
        title: 'New title',
        questions: [question('m'), question('new'), question('z')],
      ),
    );

    final loaded = (await repository.getPacks('user1')).single;
    expect(loaded.title, 'New title');
    expect(ids(loaded), ['m', 'new', 'z']);
    expect(await db.query('pack_questions'), hasLength(3));
  });

  test('a failed edit leaves the old pack as it was', () async {
    await repository.savePack(pack('p1'));

    // The repeated question id fails after the pack row and the first
    // question have been written.
    await expectLater(
      repository.savePack(
        pack('p1', title: 'Broken', questions: [question('x'), question('x')]),
      ),
      throwsA(isA<DatabaseException>()),
    );

    final loaded = (await repository.getPack('p1'))!;
    expect(loaded.title, 'Capitals');
    expect(ids(loaded), ['z', 'a', 'm']);
  });

  test('a failed new pack leaves nothing behind', () async {
    await expectLater(
      repository.savePack(
        pack('p1', questions: [question('x'), question('x')]),
      ),
      throwsA(isA<DatabaseException>()),
    );

    expect(await db.query('question_packs'), isEmpty);
    expect(await db.query('pack_questions'), isEmpty);
  });

  test('lists only this creator\'s packs, newest first', () async {
    await repository.savePack(pack('old', day: 1));
    await repository.savePack(pack('new', day: 15));
    await repository.savePack(pack('other', creatorId: 'user2'));

    final packs = await repository.getPacks('user1');

    expect([for (final p in packs) p.id], ['new', 'old']);
  });

  test('deleting a pack removes it and its questions only', () async {
    await repository.savePack(pack('p1'));
    await repository.savePack(pack('p2'));

    await repository.deletePack('p1');

    expect(await repository.getPack('p1'), isNull);
    expect(ids((await repository.getPack('p2'))!), ['z', 'a', 'm']);
    expect(await db.query('pack_questions'), hasLength(3));
  });
}
