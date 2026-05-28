import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/api_constants.dart';

Map<String, String> _authJsonHeaders(String? token) {
  return <String, String>{
    'Accept': 'application/json, text/plain, */*',
    'Content-Type': 'application/json; charset=utf-8',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
}

Map<String, dynamic> _asMapData(dynamic data) {
  if (data is Map<String, dynamic>) {
    return data;
  }
  if (data is String) {
    return jsonDecode(data) as Map<String, dynamic>;
  }
  if (data is Map) {
    return Map<String, dynamic>.from(data.map((k, v) => MapEntry(k.toString(), v)));
  }
  throw const FormatException('Phản hồi API không phải JSON object');
}

/// POST/PUT/DELETE dùng [http] (fetch) thay vì Dio: trên **web** gửi JSON ổn định; đồng thời luôn kiểm tra mã HTTP (Dio cũ `validateStatus` &lt;600 nên 4xx không ném → form tưởng lưu được).
Map<String, dynamic> _jsonFromHttpResponse(http.Response r) {
  if (r.statusCode < 200 || r.statusCode >= 300) {
    if (r.body.isNotEmpty) {
      try {
        final m = _asMapData(r.body);
        final err = m['error']?.toString();
        if (err != null && err.isNotEmpty) {
          throw StateError(err);
        }
      } on StateError {
        rethrow;
      } catch (_) {
        // JSON không parse được — báo mã lỗi
      }
    }
    throw StateError('Lỗi HTTP ${r.statusCode}');
  }
  if (r.body.trim().isEmpty) {
    return const {'ok': true};
  }
  return _asMapData(r.body);
}

/// Client gọi API backend nội bộ (JSON + upload).
class XemphimApiClient {
  XemphimApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), ''),
        connectTimeout: const Duration(seconds: 45),
        receiveTimeout: const Duration(seconds: 60),
        headers: const {
          'Accept': 'application/json, text/plain, */*',
        },
        validateStatus: (s) => s != null && s < 600,
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          if (authToken != null && authToken!.isNotEmpty) {
            o.headers['Authorization'] = 'Bearer $authToken';
          }
          return h.next(o);
        },
      ),
    );
  }

  late final Dio _dio;
  String? authToken;

  Uri _uri(String path, [Map<String, String>? query]) {
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse('${ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), '')}$p')
        .replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> getJson(String path, [Map<String, String>? query]) async {
    final u = _uri(path, query);
    final res = await _dio.get<dynamic>(u.toString());
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final u = _uri(path);
    final r = await http.post(
      u,
      headers: _authJsonHeaders(authToken),
      body: jsonEncode(data ?? <String, dynamic>{}),
    );
    return _jsonFromHttpResponse(r);
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final u = _uri(path);
    final r = await http.put(
      u,
      headers: _authJsonHeaders(authToken),
      body: jsonEncode(data ?? <String, dynamic>{}),
    );
    return _jsonFromHttpResponse(r);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final u = _uri(path);
    final r = await http.delete(
      u,
      headers: {
        'Accept': 'application/json, text/plain, */*',
        if (authToken != null && authToken!.isNotEmpty) 'Authorization': 'Bearer $authToken',
      },
    );
    return _jsonFromHttpResponse(r);
  }

  /// Upload thân nhị phân (máy chủ: `?kind=poster&filename=a.jpg`) — cần token admin.
  /// Gom [stream] thành mảng byte rồi gọi [uploadFileBytes] (dùng `http`, ổn trên web).
  Future<Map<String, dynamic>> uploadFile({
    required String kind,
    required String filename,
    required Stream<List<int>> stream,
  }) async {
    final all = <int>[];
    await for (final c in stream) {
      all.addAll(c);
    }
    return uploadFileBytes(
      kind: kind,
      filename: filename,
      bytes: all,
    );
  }

  /// Upload từ file (mọi nền tảng).
  /// Dùng [package:http] thay vì Dio cho body thuần: trên **web** fetch gửi `Uint8List` ổn định; Dio+stream/adapter web dễ lỗi thầm lặng.
  Future<Map<String, dynamic>> uploadFileBytes({
    required String kind,
    required String filename,
    required List<int> bytes,
  }) async {
    final b = _dio.options.baseUrl;
    final q = 'kind=${Uri.encodeComponent(kind)}&filename=${Uri.encodeComponent(filename)}';
    final uri = Uri.parse('$b/api/admin/upload?$q');
    final body = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    final t = authToken;
    final r = await http.post(
      uri,
      body: body,
      headers: {
        'Content-Type': 'application/octet-stream',
        'Accept': 'application/json, text/plain, */*',
        if (t != null && t.isNotEmpty) 'Authorization': 'Bearer $t',
      },
    );
    if (r.body.isEmpty) {
      if (r.statusCode < 200 || r.statusCode >= 300) {
        throw StateError('Lỗi tải lên (HTTP ${r.statusCode})');
      }
      throw StateError('Máy chủ không trả dữ liệu sau khi tải lên');
    }
    final map = _asMapData(r.body);
    if (r.statusCode < 200 || r.statusCode >= 300) {
      final err = map['error']?.toString() ?? 'Lỗi tải lên (HTTP ${r.statusCode})';
      throw StateError(err);
    }
    if (map['ok'] == false && map['error'] != null) {
      throw StateError(map['error'].toString());
    }
    if (map['file'] == null) {
      throw StateError('Phản hồi tải lên thiếu thông tin file');
    }
    return map;
  }

  Map<String, dynamic> _asMap(dynamic data) => _asMapData(data);

  Future<void> clearResponseCache() async {}

  Future<void> close() async {
    _dio.close();
  }
}
