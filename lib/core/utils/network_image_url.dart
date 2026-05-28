import '../constants/api_constants.dart';

/// `true` nếu giữ nguyên `http://` (dev: API chỉ HTTP, không có TLS trên 8080).
bool _keepHttpUrl(String url) {
  final u = Uri.tryParse(url);
  if (u == null || u.scheme != 'http') return false;
  final h = u.host.toLowerCase();
  if (h == '127.0.0.1' || h == 'localhost' || h == '::1') return true;
  try {
    final base = Uri.parse(ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), ''));
    if (u.host == base.host && _effectivePort(u) == _effectivePort(base)) {
      return true;
    }
  } catch (_) {}
  return false;
}

int _effectivePort(Uri u) {
  if (u.hasPort) return u.port;
  if (u.scheme == 'https') return 443;
  if (u.scheme == 'http') return 80;
  return 0;
}

/// Chuẩn hóa URL ảnh cho Web (tránh mixed content https trang + http ảnh),
/// **không** đổi `http://127.0.0.1` / API nội bộ sang https (server dev không bật TLS → [ERR_CONNECTION_CLOSED]).
String normalizeNetworkImageUrl(String raw) {
  var t = raw.trim();
  if (t.isEmpty) return t;
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://')) {
    if (_keepHttpUrl(t)) {
      return t;
    }
    return 'https://${t.substring(7)}';
  }
  return t;
}

/// Header bổ sung cho [CachedNetworkImage] (mobile/desktop). Trên Web không dùng (tránh CORS).
Map<String, String>? webImageRequestHeaders(String normalizedUrl) {
  final u = normalizedUrl.toLowerCase();
  if (u.contains('vsmov.com') || u.contains('streamvsmov.com')) {
    return {
      'Referer': 'https://vsmov.com/',
      'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
    };
  }
  if (u.contains('image.tmdb.org') || u.contains('themoviedb.org')) {
    return {
      'Referer': 'https://www.themoviedb.org/',
      'Accept': 'image/*,*/*;q=0.8',
    };
  }
  return null;
}
