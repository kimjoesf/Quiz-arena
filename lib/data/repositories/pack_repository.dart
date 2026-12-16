import '../datasources/pack_local_data_source.dart';
import '../models/question_pack.dart';

/// What the view-models use to read and save question packs.
/// The view-models don't know the data comes from SQLite.
class PackRepository {
  final PackLocalDataSource local;

  PackRepository(this.local);

  Future<List<QuestionPack>> getPacks(String creatorId) =>
      local.getPacks(creatorId);

  Future<QuestionPack?> getPack(String id) => local.getPack(id);

  /// Saves a new pack or an edited one, with its questions.
  Future<void> savePack(QuestionPack pack) => local.savePack(pack);

  Future<void> deletePack(String id) => local.deletePack(id);
}
