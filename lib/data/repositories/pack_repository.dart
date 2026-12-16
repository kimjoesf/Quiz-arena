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

  PackRepository(
    this.local, {
    this.cloud,
    this.signedInUserId,
    this.cloudTimeout = const Duration(seconds: 15),
  });

  Future<List<QuestionPack>> getPacks(String creatorId) =>
      local.getPacks(creatorId);

  Future<QuestionPack?> getPack(String id) => local.getPack(id);

  /// Saves a new pack or an edited one, with its questions.
  Future<void> savePack(QuestionPack pack) => local.savePack(pack);

  Future<void> deletePack(String id) => local.deletePack(id);

  /// Uploads the pack, and only then marks it as published on the phone.
  /// Throws an [AppException] that says why it could not be shared.
  Future<void> publishPack(QuestionPack pack) async {
    final userId = _requireSignIn('Sign in to share packs.');
    final problem = _problemWith(pack);
    if (problem != null) throw AppException(problem);

    final published = pack.copyWith(
      status: 'published',
      updatedAt: DateTime.now().toUtc(),
    );
    // The cloud rules need the signed-in id as the creator. The copy on the
    // phone keeps its own, so it stays in "My packs".
    await _cloudCall(
      (cloud) => cloud.publishPack(published.copyWith(creatorId: userId)),
    );
    await local.savePack(published);
  }

  /// Packs that people have shared. Their questions are not included.
  Future<List<QuestionPack>> sharedPacks() async {
    _requireSignIn('Sign in to see shared packs.');
    return _cloudCall((cloud) => cloud.publishedPacks());
  }

  /// Fetches a shared pack and saves it for offline use.
  Future<void> downloadPack(String id, {required String playerId}) async {
    // The player's own pack must not be replaced by the shared copy.
    final saved = await local.getPack(id);
    if (saved != null && saved.creatorId == playerId) return;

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
    await local.savePack(pack);
  }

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
