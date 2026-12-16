import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/database/app_database.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/pack_local_data_source.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/models/question_pack.dart';
import 'package:quiz_arena/data/repositories/pack_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_pack_cloud.dart';

QuestionPack pack(String id, {String creatorId = 'guest', int count = 5}) =>
    QuestionPack(
      id: id,
      title: 'Pack $id',
      description: 'About $id',
      creatorId: creatorId,
      status: 'draft',
      updatedAt: DateTime.utc(2026, 12, 10),
      questions: List.generate(
        count,
        (i) => Question(
          id: 'q$i',
          text: 'Question $i?',
          options: const ['A', 'B', 'C', 'D'],
          correctIndex: 0,
        ),
      ),
    );

/// A pack that someone else has shared.
QuestionPack theirs(String id, {int count = 5}) =>
    pack(id, creatorId: 'other', count: count).copyWith(status: 'published');

Matcher failsWith(String text) => throwsA(
  isA<AppException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  late Database db;
  late PackLocalDataSource local;
  late FakePackCloud cloud;
  String? userId;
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
    local = PackLocalDataSource(db);
    cloud = FakePackCloud();
    userId = 'uid-1';
    repository = PackRepository(
      local,
      cloud: cloud,
      signedInUserId: () => userId,
      cloudTimeout: const Duration(milliseconds: 50),
    );
  });

  tearDown(() => db.close());

  Future<String> statusOf(String id) async => (await local.getPack(id))!.status;

  group('sharing', () {
    setUp(() => local.savePack(pack('p1')));

    test('uploads with the signed-in id, then marks it published', () async {
      await repository.publishPack(pack('p1'));

      final uploaded = cloud.packs['p1']!;
      expect(uploaded.creatorId, 'uid-1');
      expect(uploaded.status, 'published');
      expect(uploaded.questions, hasLength(5));
      expect(await statusOf('p1'), 'published');
      // Still one of the player's own packs on the phone.
      expect((await local.getPacks('guest')).single.id, 'p1');
    });

    test('needs a signed-in user', () async {
      userId = null;

      await expectLater(
        repository.publishPack(pack('p1')),
        failsWith('Sign in'),
      );
      expect(cloud.packs, isEmpty);
      expect(await statusOf('p1'), 'draft');
    });

    test('does not upload a pack that fails validation', () async {
      await expectLater(
        repository.publishPack(pack('p1', count: 4)),
        failsWith('5-50 questions'),
      );
      expect(cloud.packs, isEmpty);
      expect(await statusOf('p1'), 'draft');
    });

    test('stays a draft when the upload fails', () async {
      cloud.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        repository.publishPack(pack('p1')),
        failsWith('permission'),
      );
      expect(await statusOf('p1'), 'draft');
    });

    test('stays a draft when the cloud never answers', () async {
      cloud.gate = Completer();

      await expectLater(
        repository.publishPack(pack('p1')),
        failsWith('did not answer'),
      );
      expect(await statusOf('p1'), 'draft');
    });

    test('says so when the cloud is not set up', () async {
      final offline = PackRepository(local, signedInUserId: () => 'uid-1');

      await expectLater(
        offline.publishPack(pack('p1')),
        failsWith('not available'),
      );
      expect(await statusOf('p1'), 'draft');
    });
  });

  group('downloading', () {
    test('saves the whole pack for offline use', () async {
      cloud.packs['r1'] = theirs('r1');

      await repository.downloadPack('r1', playerId: 'guest');
      cloud.error = const NetworkException();
      userId = null;

      final saved = (await repository.downloadedPacks('guest')).single;
      expect(saved.id, 'r1');
      expect(
        [for (final q in saved.questions) q.id],
        ['q0', 'q1', 'q2', 'q3', 'q4'],
      );
      // It is not one of the player's own packs.
      expect(await repository.getPacks('guest'), isEmpty);
    });

    test('never replaces the player\'s own pack', () async {
      await local.savePack(pack('p1'));
      cloud.packs['p1'] = theirs('p1');

      await repository.downloadPack('p1', playerId: 'guest');

      expect((await local.getPack('p1'))!.creatorId, 'guest');
      expect(await repository.downloadedPacks('guest'), isEmpty);
    });

    test('refuses a pack that arrives without its questions', () async {
      cloud.packs['r1'] = theirs('r1');
      await repository.downloadPack('r1', playerId: 'guest');
      cloud.packs['r1'] = theirs('r1', count: 0);

      await expectLater(
        repository.downloadPack('r1', playerId: 'guest'),
        failsWith('whole pack'),
      );
      // The good copy from before is still there.
      expect((await local.getPack('r1'))!.questions, hasLength(5));
    });

    test('says when a pack is gone', () async {
      await expectLater(
        repository.downloadPack('gone', playerId: 'guest'),
        failsWith('no longer shared'),
      );
    });

    test('browsing needs a signed-in user', () async {
      userId = null;

      await expectLater(repository.sharedPacks(), failsWith('Sign in'));
    });
  });
}
