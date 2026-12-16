import '../models/question_pack.dart';

/// The question-pack part of CloudDataSource. It is on its own so that packs
/// compile and can be tested without the other features' cloud models.
abstract class PackCloudSource {
  Future<void> publishPack(QuestionPack pack);
  Future<List<QuestionPack>> publishedPacks();
  Future<QuestionPack?> fetchPack(String id);
}
