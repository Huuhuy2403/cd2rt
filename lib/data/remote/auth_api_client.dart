import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';

class AuthApiClient {
  AuthApiClient()
      : _dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), ''),
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Accept': 'application/json'},
          ),
        );

  final Dio _dio;

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    String? hoTen,
  }) async {
    final res = await _dio.post<dynamic>(
      '/auth/register',
      data: <String, dynamic>{
        'email': email,
        'password': password,
        'hoTen': hoTen,
      },
    );
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data.map((k, v) => MapEntry(k.toString(), v)));
    throw const FormatException('Phản hồi register không hợp lệ');
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await _dio.post<dynamic>(
      '/auth/login',
      data: <String, dynamic>{
        'email': email,
        'password': password,
      },
    );
    final data = res.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data.map((k, v) => MapEntry(k.toString(), v)));
    throw const FormatException('Phản hồi login không hợp lệ');
  }
}

