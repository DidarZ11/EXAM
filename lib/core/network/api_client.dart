import 'package:dio/dio.dart';

import '../config/app_config.dart';

Dio createApiClient() => Dio(
  BaseOptions(
    baseUrl: AppConfig.apiUrl,
    connectTimeout: AppConfig.timeout,
    sendTimeout: AppConfig.timeout,
    receiveTimeout: AppConfig.timeout,
    headers: {'Accept': 'application/json'},
  ),
);
