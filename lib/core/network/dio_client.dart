import 'package:dio/dio.dart';

import '../config/env.dart';
import 'error_mapping_interceptor.dart';
import 'logging_interceptor.dart';
import 'retry_interceptor.dart';
import 'token_interceptor.dart';

// Creates the Dio client used by the app. The interceptors are added in the
// order they should run.
Dio buildDioClient(
  Env env, {
  HttpClientAdapter? adapter,
  Future<void> Function(Duration)? delay,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: env.baseUrl,
      connectTimeout: env.connectTimeout,
      receiveTimeout: env.receiveTimeout,
      headers: env.defaultHeaders,
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.addAll([
    if (env.isDev) LoggingInterceptor(),
    TokenInterceptor(dio),
    RetryInterceptor(dio, minRequestGap: env.minRequestGap, delay: delay),
    ErrorMappingInterceptor(),
  ]);
  return dio;
}
