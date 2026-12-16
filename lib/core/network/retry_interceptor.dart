import 'package:dio/dio.dart';

// Retry interceptor:
//  * keeps at least [minRequestGap] between two requests, because
//    Open Trivia DB allows only one request every 5 seconds,
//  * repeats a request after a timeout, a lost connection, a 5xx server
//    error or the API's rate-limit answer (response_code 5),
//    waiting longer each time (1 s, 2 s, 4 s = exponential backoff).
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    required this.minRequestGap,
    Future<void> Function(Duration)? delay,
  }) : _delay = delay ?? Future<void>.delayed;

  final Dio _dio;
  final Duration minRequestGap;
  final Future<void> Function(Duration) _delay;
  static const maxRetries = 3;

  DateTime? _lastRequest;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final last = _lastRequest;
    if (last != null) {
      final wait = minRequestGap - DateTime.now().difference(last);
      if (wait > Duration.zero) await _delay(wait);
    }
    _lastRequest = DateTime.now();
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final data = response.data;
    final rateLimited = data is Map && data['response_code'] == 5;
    if (rateLimited && _canRetry(response.requestOptions)) {
      try {
        return handler.resolve(await _retry(response.requestOptions));
      } on DioException catch (e) {
        return handler.reject(e, true);
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (_shouldRetry(err) && _canRetry(err.requestOptions)) {
      try {
        return handler.resolve(await _retry(err.requestOptions));
      } on DioException catch (e) {
        return handler.next(e);
      }
    }
    handler.next(err);
  }

  bool _shouldRetry(DioException err) {
    final status = err.response?.statusCode ?? 0;
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError ||
        status >= 500;
  }

  bool _canRetry(RequestOptions options) =>
      ((options.extra['retries'] as int?) ?? 0) < maxRetries;

  // Waits (1 s, 2 s, 4 s...) and sends the same request again.
  Future<Response> _retry(RequestOptions options) async {
    final retries = (options.extra['retries'] as int?) ?? 0;
    options.extra['retries'] = retries + 1;
    await _delay(Duration(seconds: 1 << retries));
    return _dio.fetch(options);
  }
}
