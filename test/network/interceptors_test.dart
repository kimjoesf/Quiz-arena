import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/config/env.dart';
import 'package:quiz_arena/core/errors/app_exception.dart';
import 'package:quiz_arena/core/network/error_mapping_interceptor.dart';
import 'package:quiz_arena/core/network/retry_interceptor.dart';
import 'package:quiz_arena/core/network/token_interceptor.dart';
import 'package:quiz_arena/data/datasources/otdb_api.dart';

/// A fake server: answers each request with the next reply for its path,
/// so the tests run without internet.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.replies);
  final Map<String, List<Object>>
  replies; // path -> JSON bodies or status codes
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies[options.path]!.removeAt(0);
    final status = reply is int ? reply : 200;
    final body = reply is int ? '{}' : jsonEncode(reply);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const question = {
  'question': 'What%20is%202%2B2%3F',
  'correct_answer': '4',
  'incorrect_answers': ['1', '2', '3'],
  'difficulty': 'easy',
};

OtdbApi apiWith(FakeServer server) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.dev.baseUrl,
      connectTimeout: Env.dev.connectTimeout,
      receiveTimeout: Env.dev.receiveTimeout,
      headers: Env.dev.defaultHeaders,
    ),
  );
  dio.httpClientAdapter = server;
  dio.interceptors.addAll([
    TokenInterceptor(dio),
    RetryInterceptor(
      dio,
      minRequestGap: Env.dev.minRequestGap,
      delay: (_) async {}, // no real waiting in tests
    ),
    ErrorMappingInterceptor(),
  ]);
  return OtdbApi(dio);
}

void main() {
  test('categories are parsed from the API', () async {
    final server = FakeServer({
      '/api_category.php': [
        {
          'trivia_categories': [
            {'id': 9, 'name': 'General Knowledge'},
          ],
        },
      ],
    });

    final categories = await apiWith(server).fetchCategories();

    expect(categories.single.id, '9');
    expect(categories.single.name, 'General Knowledge');
  });

  test('token interceptor adds a token and decodes the question', () async {
    final server = FakeServer({
      '/api_token.php': [
        {'response_code': 0, 'token': 'abc'},
      ],
      '/api.php': [
        {
          'response_code': 0,
          'results': [question],
        },
      ],
    });

    final questions = await apiWith(server)
        .fetchQuestions(categoryId: '9', difficulty: 'easy', amount: 1);

    expect(server.requests.last.queryParameters['token'], 'abc');
    expect(questions.single.text, 'What is 2+2?');
    expect(questions.single.options[questions.single.correctIndex], '4');
  });

  test(
    'an expired token (code 3) is renewed and the request repeated',
    () async {
      final server = FakeServer({
        '/api_token.php': [
          {'response_code': 0, 'token': 'old'},
          {'response_code': 0, 'token': 'new'},
        ],
        '/api.php': [
          {'response_code': 3, 'results': []},
          {
            'response_code': 0,
            'results': [question],
          },
        ],
      });

      final questions = await apiWith(server)
          .fetchQuestions(categoryId: '9', difficulty: 'easy', amount: 1);

      expect(questions, hasLength(1));
      expect(server.requests.last.queryParameters['token'], 'new');
    },
  );

  test('retry interceptor repeats a request after a server error', () async {
    final server = FakeServer({
      '/api_category.php': [
        500,
        {'trivia_categories': []},
      ],
    });

    await apiWith(server).fetchCategories();

    expect(server.requests, hasLength(2));
  });

  test('error mapping turns response_code 1 into a clear message', () async {
    final server = FakeServer({
      '/api_token.php': [
        {'response_code': 0, 'token': 'abc'},
      ],
      '/api.php': [
        {'response_code': 1, 'results': []},
      ],
    });

    expect(
      apiWith(server)
          .fetchQuestions(categoryId: '9', difficulty: 'hard', amount: 50),
      throwsA(isA<NoQuestionsException>()),
    );
  });

  test('prod is chosen with --dart-define=ENV=prod, dev by default', () {
    expect(Env.fromDefine().isDev, true);
    expect(Env.prod.isDev, false);
  });
}
