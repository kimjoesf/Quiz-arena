import 'package:dio/dio.dart';

// Header interceptor for Open Trivia DB session tokens.
// A token makes the API remember which questions we already got, so they
// don't repeat. This interceptor:
//  1. asks for a token before the first question request,
//  2. adds it to every question request,
//  3. gets a new token and repeats the request once when the API answers
//     response_code 3 (token not found) or 4 (token used up).
class TokenInterceptor extends Interceptor {
  TokenInterceptor(this._dio);
  final Dio _dio;
  String? _token;

  static const _questionsPath = '/api.php';
  static const _tokenPath = '/api_token.php';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.path == _questionsPath) {
      try {
        _token ??= await _requestToken();
        options.queryParameters['token'] = _token;
      } on DioException catch (e) {
        return handler.reject(e, true);
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;
    final code = _responseCode(response.data);
    final tokenProblem = code == 3 || code == 4;
    if (options.path == _questionsPath &&
        tokenProblem &&
        options.extra['tokenRenewed'] != true) {
      try {
        _token = null; // forget the bad token; onRequest gets a new one
        options.extra['tokenRenewed'] = true;
        options.queryParameters.remove('token');
        return handler.resolve(await _dio.fetch(options));
      } on DioException catch (e) {
        return handler.reject(e, true);
      }
    }
    handler.next(response);
  }

  Future<String> _requestToken() async {
    final response = await _dio.get(
      _tokenPath,
      queryParameters: {'command': 'request'},
    );
    return (response.data as Map)['token'] as String;
  }

  static int? _responseCode(Object? data) =>
      data is Map ? data['response_code'] as int? : null;
}
