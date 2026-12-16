import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

// Prints each request and response. dio_client.dart only adds it in dev builds.
// The session token is hidden so it never appears in logs.
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('--> ${options.method} ${_hideToken(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
      '<-- ${response.statusCode} ${_hideToken(response.requestOptions.uri)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '<-- ERROR ${err.type.name} ${_hideToken(err.requestOptions.uri)}',
    );
    handler.next(err);
  }

  static String _hideToken(Uri uri) {
    if (!uri.queryParameters.containsKey('token')) return uri.toString();
    final query = Map<String, String>.from(uri.queryParameters);
    query['token'] = '***';
    return uri.replace(queryParameters: query).toString();
  }
}
