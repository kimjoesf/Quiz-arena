import '../models/question_pack.dart';

/// The question-pack part of CloudDataSource. It is on its own so that packs
/// compile and can be tested without the other features' cloud models.
abstract class PackCloudSource {
  /// Uploads the pack and its questions, replacing any copy with this id.
  Future<void> publishPack(QuestionPack pack);

  /// The shared packs, without their questions.
  Future<List<QuestionPack>> publishedPacks();

  /// One shared pack with its questions, or null when it is not there.
  Future<QuestionPack?> fetchPack(String id);
}
