import '../constants/api_constants.dart';

/// Chuẩn hóa URL ảnh / video (đường tuyệt đối hoặc `/files/...` trên backend).
String resolveVsmovMediaUrl(String? raw) {
  if (raw == null) return '';
  var t = raw.trim();
  if (t.isEmpty) return '';
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://') || t.startsWith('https://')) return t;
  final base = ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), '');
  if (t.startsWith('/')) return '$base$t';
  return '$base/$t';
}

/// Ảnh diễn viên: URL đầy đủ từ API hoặc tương đối so với [ApiConstants.apiBase].
String? resolveActorAvatarUrl(String? raw) {
  if (raw == null) return null;
  final t = raw.trim();
  if (t.isEmpty) return null;
  if (t.startsWith('//')) return 'https:$t';
  if (t.startsWith('http://') || t.startsWith('https://')) return t;
  if (t.startsWith('/files/') || t.startsWith('/')) {
    return resolveVsmovMediaUrl(t);
  }
  return resolveVsmovMediaUrl(t);
}
