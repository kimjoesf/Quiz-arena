import 'dart:async';

import 'package:quiz_arena/data/datasources/pack_cloud_source.dart';
import 'package:quiz_arena/data/models/question_pack.dart';

/// The pack part of the cloud, in memory. Tests can make it slow or failing.
class FakePackCloud implements PackCloudSource {
  final Map<String, QuestionPack> packs = {};
  Object? error;
  int uploads = 0; // successful publishPack calls

  /// While set, every call waits until it is completed.
  Completer<void>? gate;

  Future<void> _call() async {
    await gate?.future;
    if (error != null) throw error!;
  }

  @override
  Future<void> publishPack(QuestionPack pack) async {
    await _call();
    packs[pack.id] = pack;
    uploads++;
  }

  // Like Firestore, the list comes without the questions.
  @override
  Future<List<QuestionPack>> publishedPacks() async {
    await _call();
    return [for (final p in packs.values) p.copyWith(questions: const [])];
  }

  @override
  Future<QuestionPack?> fetchPack(String id) async {
    await _call();
    return packs[id];
  }
}
