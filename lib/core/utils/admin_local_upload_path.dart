/// Sửa đường dẫn tên file upload kiểu `f_<thờiGian>_<số>.<ext>` khi bị thiếu thư mục `/files/.../`.
bool looksLikeServerUploadName(String name) {
  return RegExp(r'^f_\d+_\d+').hasMatch(name);
}

int _effectivePort(Uri u) {
  if (u.hasPort) return u.port;
  if (u.scheme == 'https') return 443;
  if (u.scheme == 'http') return 80;
  return 0;
}

bool _isLoopbackHost(String host) {
  final h = host.toLowerCase();
  return h == 'localhost' || h == '127.0.0.1' || h == '::1';
}

/// `http://127.0.0.1:8080` và `http://localhost:8080` coi là cùng gốc với [apiBase] (cùng scheme/port).
bool isUrlSameApiFilesOrigin(String fullUrl, String apiBase) {
  if (!fullUrl.startsWith('http://') && !fullUrl.startsWith('https://')) {
    return false;
  }
  final u = Uri.parse(fullUrl);
  final base = Uri.parse(apiBase.replaceAll(RegExp(r'/$'), ''));
  if (u.scheme != base.scheme) return false;
  if (_effectivePort(u) != _effectivePort(base)) return false;
  if (u.host == base.host) return true;
  return _isLoopbackHost(u.host) && _isLoopbackHost(base.host);
}

/// [filesSubdir] — ví dụ: `posters`, `backdrops`, `videos`, `actors` (bên trong `/files/...`).
String healBareUploadPath(String raw, String filesSubdir) {
  var t = raw.trim();
  if (t.isEmpty) {
    return '';
  }
  if (t.startsWith('http://') || t.startsWith('https://')) {
    return raw.trim();
  }
  if (t.startsWith('//')) {
    return raw.trim();
  }
  if (t.startsWith('/files/')) {
    return t;
  }
  final segs = t.split('/').where((e) => e.isNotEmpty).toList();
  if (segs.length == 1) {
    final name = segs[0];
    if (looksLikeServerUploadName(name)) {
      return '/files/$filesSubdir/$name';
    }
  }
  return t;
}

/// Chuẩn hóa trước khi gửi API: URL API → path; tên lẻ `f_...` → `/files/.../f_...`.
String pathForApiWithUploadHeal(
  String s,
  String filesSubdir, {
  required String apiBase,
}) {
  if (s.isEmpty) {
    return '';
  }
  final t = s.trim();
  if (t.startsWith('http://') || t.startsWith('https://')) {
    final base = apiBase.replaceAll(RegExp(r'/$'), '');
    if (t.startsWith(base)) {
      return healBareUploadPath(Uri.parse(t).path, filesSubdir);
    }
    if (isUrlSameApiFilesOrigin(t, apiBase)) {
      final p = Uri.parse(t).path;
      if (p.isNotEmpty) {
        return healBareUploadPath(p, filesSubdir);
      }
    }
    return t;
  }
  final rel = t.startsWith('/') ? t : '/$t';
  return healBareUploadPath(rel, filesSubdir);
}
