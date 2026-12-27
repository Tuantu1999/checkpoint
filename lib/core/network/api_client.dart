import 'package:dio/dio.dart';

/// Central Dio client for future Spring Boot API integration.
/// Mock repositories are used by default in the current phase.
class ApiClient {
  final Dio dio;

  ApiClient({required String baseUrl})
      : dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        )) {
    dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));
    // TODO: Add auth interceptor when backend is connected.
  }
}

class ApiConfig {
  ApiConfig._();
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api/v1', // Android emulator localhost
  );
}
