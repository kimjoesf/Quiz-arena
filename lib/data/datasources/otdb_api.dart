import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../../core/network/error_mapping_interceptor.dart';
import '../models/category.dart';
import '../models/question.dart';

// Remote data source for the Open Trivia Database. All requests go through the
// single configured Dio client, so tokens, retries and error mapping apply.
class OtdbApi {
  OtdbApi(this._dio);
  final Dio _dio;

  Future<List<Category>> fetchCategories() async {
    final data = await _get('/api_category.php', {});
    final list = data['trivia_categories'];
    if (list is! List) throw const InvalidResponseException();
    final categories = <Category>[];
    for (final item in list) {
      categories.add(Category.fromOtdb(Map<String, dynamic>.from(item as Map)));
    }
    return categories;
  }

  Future<List<Question>> fetchQuestions({
    required String categoryId,
    required String difficulty,
    required int amount,
  }) async {
    final data = await _get('/api.php', {
      'amount': amount,
      'category': categoryId,
      'difficulty': difficulty,
      'type': 'multiple',
      'encode': 'url3986',
    });
    final results = data['results'];
    if (results is! List) throw const InvalidResponseException();
    final questions = <Question>[];
    for (final item in results) {
      final json = Map<String, dynamic>.from(item as Map);
      questions.add(Question.fromOtdb(json, categoryId: categoryId));
    }
    return questions;
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> query,
  ) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw ErrorMappingInterceptor.unwrap(e);
    }
  }
}
