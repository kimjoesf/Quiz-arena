import '../models/question_pack.dart';
import 'cloud_data_source.dart';
import 'pack_cloud_source.dart';

/// Gives PackRepository the pack part of the app's cloud. The Firestore code
/// stays in FirestoreDataSource; this class only passes the calls on.
class CloudPackSource implements PackCloudSource {
  final CloudDataSource _cloud;

  CloudPackSource(this._cloud);

  @override
  Future<void> publishPack(QuestionPack pack) => _cloud.publishPack(pack);

  @override
  Future<List<QuestionPack>> publishedPacks() => _cloud.publishedPacks();

  @override
  Future<QuestionPack?> fetchPack(String id) => _cloud.fetchPack(id);
}
