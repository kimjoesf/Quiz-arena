import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/services/sync_service.dart';
import 'package:quiz_arena/data/datasources/match_local_data_source.dart';
import 'package:quiz_arena/data/models/match_record.dart';
import 'package:quiz_arena/data/repositories/match_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db.dart';

void main() {
  late Database db;
  late MatchRepository repo;
  late List<MatchUpload> uploaded;
  late bool cloudFails;
  late String? userId;
  late SyncService sync;

  setUp(() async {
    db = await openTestDb();
    repo = MatchRepository(MatchLocalDataSource(db));
    uploaded = [];
    cloudFails = false;
    userId = 'p1';
    sync = SyncService(
      matches: repo,
      upload: (upload) async {
        if (cloudFails) throw Exception('offline');
        uploaded.add(upload);
        return true;
      },
      signedInUserId: () => userId,
      connectivity: const Stream.empty(),
    );
    await repo.savePlayer(testPlayer());
    await repo.saveMatch(testMatch('m1'), [], testPlayer(), isSignedIn: true);
  });

  tearDown(() async {
    sync.dispose();
    await db.close();
  });

  Future<Map<String, Object?>> queueRow() async =>
      (await db.query('pending_scores')).single;

  test('a successful upload deletes the row', () async {
    await sync.sync();

    expect(uploaded.single.matchId, 'm1');
    expect(await db.query('pending_scores'), isEmpty);
  });

  test('a failed upload counts the attempt and keeps the row', () async {
    cloudFails = true;
    await sync.sync();

    final row = await queueRow();
    expect(row['attempts'], 1);
    expect(row['status'], 'pending');
    expect(row['last_error'], contains('offline'));
  });

  test('after the max attempts the row is marked failed', () async {
    cloudFails = true;
    for (var i = 0; i < SyncService.maxAttempts; i++) {
      await sync.sync();
    }
    expect((await queueRow())['status'], 'failed');

    // A failed row is not tried again.
    cloudFails = false;
    await sync.sync();
    expect(uploaded, isEmpty);
  });

  test('rows stuck in processing are uploaded after a restart', () async {
    await db.update('pending_scores', {'status': 'processing'});

    await sync.start();

    expect(uploaded, hasLength(1));
    expect(await db.query('pending_scores'), isEmpty);
  });

  test('a guest never syncs', () async {
    userId = null;
    await sync.sync();

    expect(uploaded, isEmpty);
    expect(await db.query('pending_scores'), hasLength(1));
  });
}
