import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/database/app_database.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/packs/packs_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

QuestionPack pack(String id, {String creatorId = 'guest'}) => QuestionPack(
  id: id,
  title: 'Pack $id',
  description: 'About $id',
  creatorId: creatorId,
  status: 'draft',
  updatedAt: DateTime.utc(2026, 12, 10),
);

Future<SettingsRepository> settingsFor(String? playerId) async {
  SharedPreferences.setMockInitialValues({'current_player_id': ?playerId});
  return SettingsRepository(await SharedPreferences.getInstance());
}

void main() {
  late Database db;
  late PackRepository repository;
  late PacksViewModel viewModel;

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
    viewModel = PacksViewModel(repository, await settingsFor(null));
  });

  tearDown(() => db.close());

  test('starts loading, then has no packs', () async {
    expect(viewModel.isLoading, isTrue);

    await viewModel.load();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.packs, isEmpty);
  });

  test('uses the current player id, or the guest id before sign-in', () async {
    expect(viewModel.currentPlayerId, 'guest');

    final signedIn = PacksViewModel(repository, await settingsFor('user1'));
    expect(signedIn.currentPlayerId, 'user1');
  });

  test('loads only the current player\'s packs', () async {
    await repository.savePack(pack('mine', creatorId: 'user1'));
    await repository.savePack(pack('theirs', creatorId: 'user2'));
    final signedIn = PacksViewModel(repository, await settingsFor('user1'));

    await signedIn.load();

    expect([for (final p in signedIn.packs) p.id], ['mine']);
  });

  test('save, publish and delete reach the database', () async {
    await viewModel.load();

    expect(await viewModel.save(pack('p1')), isTrue);
    expect(viewModel.packs.single.title, 'Pack p1');

    expect(await viewModel.publish('p1'), isTrue);
    expect((await repository.getPack('p1'))!.status, 'published');
    expect(viewModel.packs.single.status, 'published');

    expect(await viewModel.delete('p1'), isTrue);
    expect(await repository.getPack('p1'), isNull);
    expect(viewModel.packs, isEmpty);
  });

  test('reports a load error and recovers on retry', () async {
    await db.execute('ALTER TABLE question_packs RENAME TO hidden');

    await viewModel.load();
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, isNotNull);

    await db.execute('ALTER TABLE hidden RENAME TO question_packs');
    await viewModel.load();
    expect(viewModel.errorMessage, isNull);
  });

  test('returns false when a change fails', () async {
    await viewModel.load();
    await db.execute('DROP TABLE pack_questions');
    await db.execute('DROP TABLE question_packs');

    expect(await viewModel.save(pack('p1')), isFalse);
    expect(await viewModel.delete('p1'), isFalse);
    expect(await viewModel.publish('p1'), isFalse);
  });
}
