import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/cloud_guard.dart';
import '../../domain/validators.dart';
import '../datasources/pack_cloud_source.dart';
import '../datasources/pack_local_data_source.dart';
import '../models/question_pack.dart';

/// What the view-models use to read, save and share question packs.
/// The view-models don't know the data comes from SQLite or the cloud.
class PackRepository {
  final PackLocalDataSource local;

  /// Null while the cloud is not set up: packs then stay on the phone.
  final PackCloudSource? cloud;

  /// Returns the signed-in user's id, or null when nobody is signed in.
  final String? Function()? signedInUserId;

  /// How long to wait for the cloud. Offline, Firestore never answers a write.
  final Duration cloudTimeout;

  Future<void>? _retry; // the retry that is running now
  bool _retryAgain = false;

  PackRepository(
    this.local, {
    this.cloud,
    this.signedInUserId,
    this.cloudTimeout = const Duration(seconds: 15),
  });

  /// The packs this player made, newest first.
  Future<List<QuestionPack>> getPacks(String creatorId) =>
      local.getPacks(creatorId);

  /// One saved pack, or null when it is not on the phone.
  Future<QuestionPack?> getPack(String id) => local.getPack(id);

  /// Saves a new pack or an edited one, with its questions.
  Future<void> savePack(QuestionPack pack) => local.savePack(pack);

  /// Removes the pack from the phone. A shared copy stays in the cloud.
  Future<void> deletePack(String id) => local.deletePack(id);

  /// Uploads the pack, and only then marks it as published on the phone.
  /// Without a connection it is saved as 'waiting' and uploaded later.
  /// Throws an [AppException] that says why it could not be shared.
  Future<void> publishPack(QuestionPack pack) async {
    final userId = _requireSignIn('Sign in to share packs.');
    final problem = _problemWith(pack);
    if (problem != null) throw AppException(problem);

    final published = pack.copyWith(
      status: 'published',
      updatedAt: DateTime.now().toUtc(),
    );
    try {
      await _upload(published, userId);
    } on NetworkException {
      await local.savePack(
        published.copyWith(status: 'waiting'),
        uploadUserId: userId,
      );
      return;
    }
    await local.savePack(published);
  }

  /// Uploads the signed-in user's waiting packs. Safe to call at any time:
  /// only one retry runs at once, and a pack keeps its id, so uploading it
  /// again replaces the cloud copy instead of adding a second one.
  Future<void> retryWaitingUploads() {
    // A call during a retry means "go round once more when you finish".
    if (_retry != null) _retryAgain = true;
    return _retry ??= _retryUntilDone().whenComplete(() => _retry = null);
  }

  Future<void> _retryUntilDone() async {
    do {
      _retryAgain = false;
      await _uploadWaiting();
    } while (_retryAgain);
  }

  Future<void> _uploadWaiting() async {
    final userId = signedInUserId?.call();
    if (userId == null || cloud == null) return;

    for (final waiting in await local.getWaitingPacks(userId)) {
      var status = 'published';
      try {
        await _upload(waiting.copyWith(status: status), userId);
      } on NetworkException {
        return; // still offline: try again later
      } on RateLimitException {
        return;
      } on AppException catch (error) {
        // Retrying cannot fix this. As a draft it can be shared again, and
        // the user then sees the reason.
        debugPrint('Could not upload a waiting pack: ${error.message}');
        status = 'draft';
      }
      // The pack may have been edited or deleted during the upload. An edited
      // one stays waiting, so the newer version is sent too.
      final current = await local.getPack(waiting.id);
      if (current == null) continue;
      if (current.updatedAt.isAtSameMomentAs(waiting.updatedAt)) {
        await local.savePack(current.copyWith(status: status));
      } else {
        _retryAgain = true;
      }
    }
  }

  // The cloud rules need the signed-in id as the creator. The copy on the
  // phone keeps its own, so it stays in "My packs".
  Future<void> _upload(QuestionPack pack, String userId) => _cloudCall(
    (cloud) => cloud.publishPack(pack.copyWith(creatorId: userId)),
  );

  /// Packs that people have shared. Their questions are not included.
  Future<List<QuestionPack>> sharedPacks() async {
    _requireSignIn('Sign in to see shared packs.');
    return _cloudCall((cloud) => cloud.publishedPacks());
  }

  /// Fetches a shared pack and saves it for offline use. If the phone already
  /// has this pack, the copy with the newer updatedAt is kept.
  Future<void> downloadPack(String id, {required String playerId}) async {
    _requireSignIn('Sign in to download packs.');
    final pack = await _cloudCall((cloud) => cloud.fetchPack(id));
    if (pack == null) {
      throw const AppException('This pack is no longer shared.');
    }
    // Offline, Firestore can return a pack without its questions.
    if (_problemWith(pack) != null) {
      throw const AppException(
        'The whole pack could not be downloaded. Check your connection.',
      );
    }
    final saved = await local.getPack(id);
    if (saved != null && !pack.updatedAt.isAfter(saved.updatedAt)) return;
    // A newer copy of the player's own pack must stay in "My packs".
    final own = saved != null && saved.creatorId == playerId;
    await local.savePack(own ? pack.copyWith(creatorId: playerId) : pack);
  }

  /// Other players' packs that are saved for offline use.
  Future<List<QuestionPack>> downloadedPacks(String playerId) =>
      local.getDownloadedPacks(playerId);

  String? _problemWith(QuestionPack pack) => Validators.pack(
    title: pack.title,
    description: pack.description,
    questions: pack.questions,
  );

  String _requireSignIn(String message) {
    final userId = signedInUserId?.call();
    if (userId == null) throw AuthException(message);
    return userId;
  }

  /// Runs a cloud call with a time limit and readable errors.
  Future<T> _cloudCall<T>(Future<T> Function(PackCloudSource cloud) call) {
    final source = cloud;
    if (source == null) {
      throw const AppException('Cloud sharing is not available yet.');
    }
    return cloudGuard(
      () => call(source).timeout(
        cloudTimeout,
        onTimeout: () => throw const NetworkException(
          'The cloud did not answer. Check your connection and try again.',
        ),
      ),
    );
  }
}
