import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Backend nội bộ (Shelf + MySQL) — mặc định `http://127.0.0.1:8080`.
/// Chạy: `cd server; dart run bin/server.dart`
/// Flutter/Web/Android: `--dart-define=API_BASE=http://<IP_máy_chạy_server>:8080`
abstract final class ApiConstants {
  static const String apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://127.0.0.1:8080',
  );

  /// API base dùng thực tế theo nền tảng.
  ///
  /// Lưu ý Android emulator/LDPlayer:
  /// - `127.0.0.1` / `localhost` trỏ về *máy ảo*, không phải máy chạy server.
  /// - Host machine thường truy cập qua `10.0.2.2`.
  static String get resolvedApiBase {
    final raw = apiBase.trim();
    if (raw.isEmpty) return 'http://127.0.0.1:8080';

    if (kIsWeb) return raw;
    if (defaultTargetPlatform != TargetPlatform.android) return raw;

    final u = Uri.tryParse(raw);
    if (u == null) return raw;
    final host = u.host.toLowerCase();
    final isLoopback = host == '127.0.0.1' || host == 'localhost' || host == '::1';
    if (!isLoopback) return raw;

    // Android emulator/LDPlayer → host machine.
    return u.replace(host: '10.0.2.2').toString();
  }

  /// Tham số query bổ sung (hiếm khi dùng) — dạng `key1=value1&key2=value2`.
  static const String listExtraQuery = String.fromEnvironment(
    'LIST_EXTRA_QUERY',
    defaultValue: '',
  );

  /// (Tuỳ chọn, không còn dùng mặc định) — giữ tương thích nếu còn import TMDB.
  static const String tmdbApiKey = String.fromEnvironment('TMDB_API_KEY', defaultValue: '');

  static Map<String, String> get listExtraQueryParams {
    final raw = listExtraQuery.trim();
    if (raw.isEmpty) return const {};
    final out = <String, String>{};
    for (final part in raw.split('&')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      final k = Uri.decodeQueryComponent(part.substring(0, i).trim());
      final v = Uri.decodeQueryComponent(part.substring(i + 1).trim());
      if (k.isNotEmpty) out[k] = v;
    }
    return out;
  }
}
