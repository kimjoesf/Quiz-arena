import '../../core/errors/app_exception.dart';
import '../datasources/category_local_data_source.dart';
import '../datasources/otdb_api.dart';
import '../models/category.dart';

/// Gives Game Setup its category list.
/// Online: loads from Open Trivia DB and saves a copy in SQLite.
/// Offline: returns the saved copy (or the error if nothing is saved yet).
class CategoryRepository {
  CategoryRepository(this.api, this.local);
  final OtdbApi api;
  final CategoryLocalDataSource local;

  Future<List<Category>> getCategories() async {
    try {
      final fresh = await api.fetchCategories();
      await local.saveAll(fresh);
      return fresh;
    } on AppException {
      final cached = await local.getAll();
      if (cached.isEmpty) rethrow;
      return cached;
    }
  }
}
