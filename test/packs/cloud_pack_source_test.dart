import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/data/datasources/cloud_data_source.dart';
import 'package:quiz_arena/data/datasources/cloud_pack_source.dart';
import 'package:quiz_arena/data/models/question_pack.dart';

import 'fake_pack_cloud.dart';

/// A CloudDataSource in memory. Only the pack methods are needed here; calling
/// any other method fails the test.
class FakeCloudData extends FakePackCloud implements CloudDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeCloudData cloud;
  late CloudPackSource source;

  final pack = QuestionPack(
    id: 'p1',
    title: 'Pack',
    description: 'About it',
    creatorId: 'uid-1',
    status: 'published',
    updatedAt: DateTime.utc(2026, 12, 10),
  );

  setUp(() {
    cloud = FakeCloudData();
    source = CloudPackSource(cloud);
  });

  test('publishPack sends the pack to the cloud', () async {
    await source.publishPack(pack);

    expect(cloud.packs['p1'], same(pack));
  });

  test('publishedPacks returns the cloud list', () async {
    cloud.packs['p1'] = pack;

    final packs = await source.publishedPacks();

    expect(packs.map((p) => p.id), ['p1']);
  });

  test('fetchPack returns the pack, or null when it is not there', () async {
    cloud.packs['p1'] = pack;

    expect(await source.fetchPack('p1'), same(pack));
    expect(await source.fetchPack('missing'), isNull);
  });

  test('cloud errors reach the caller', () {
    cloud.error = const AppException('No permission');

    expect(source.publishPack(pack), throwsA(isA<AppException>()));
    expect(source.publishedPacks(), throwsA(isA<AppException>()));
    expect(source.fetchPack('p1'), throwsA(isA<AppException>()));
  });
}
