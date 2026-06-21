import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_constants.dart';

class ApiService {
  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 40),
        receiveTimeout: const Duration(seconds: 40),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = _getAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            // Try to refresh session
            try {
              await Supabase.instance.client.auth.refreshSession();
              final token = _getAccessToken();
              if (token != null) {
                e.requestOptions.headers['Authorization'] = 'Bearer $token';
                final cloneReq = await _dio.fetch(e.requestOptions);
                handler.resolve(cloneReq);
                return;
              }
            } catch (_) {}
          }
          handler.next(e);
        },
      ),
    );
  }

  String? _getAccessToken() {
    return Supabase.instance.client.auth.currentSession?.accessToken;
  }

  Future<Response> post(String path, {Map<String, dynamic>? body}) async {
    return _dio.post(path, data: body);
  }

  Future<Response> get(String path, {Map<String, dynamic>? params}) async {
    return _dio.get(path, queryParameters: params);
  }

  Future<Response> patch(String path, {Map<String, dynamic>? body}) async {
    return _dio.patch(path, data: body);
  }
}
