import 'package:dio/dio.dart';

import '../errors/app_exception.dart';

// Turns Dio errors and Open Trivia DB's own response codes into the app's
// exception types (app_exception.dart), which have user-friendly messages.
// It is the last interceptor, so it sees what the others could not fix.
class ErrorMappingInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final error = fromResponseCode(response.data);
    if (error == null) return handler.next(response);
    handler.reject(
      DioException(
        requestOptions: response.requestOptions,
        response: response,
        error: error,
      ),
    );
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err.copyWith(error: fromDioError(err)));
  }

  /// Open Trivia DB puts a response_code in every answer (0 means success).
  static AppException? fromResponseCode(Object? data) {
    if (data is! Map) return null;
    return switch (data['response_code']) {
      1 => const NoQuestionsException(),
      2 => const InvalidResponseException(),
      3 || 4 => const SessionExpiredException(),
      5 => const RateLimitException(),
      _ => null,
    };
  }

  static AppException fromDioError(DioException err) {
    if (err.error is AppException) return err.error! as AppException;
    final status = err.response?.statusCode ?? 0;
    if (status == 429) return const RateLimitException();
    if (status >= 500) return const ServerException();
    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => const NetworkException(),
      _ => const InvalidResponseException(),
    };
  }

  /// Used by the API class: gives the AppException inside a DioException.
  static AppException unwrap(DioException e) => fromDioError(e);
}
