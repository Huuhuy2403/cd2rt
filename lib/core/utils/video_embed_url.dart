/// Trả về **id video** YouTube nếu [raw] là link watch/embed/shorts/ytu.be; không phải thì `null`.
String? youtubeVideoIdFromUrl(String raw) {
  var t = raw.trim();
  if (t.isEmpty) return null;
  final u = Uri.tryParse(t);
  if (u == null) return null;
  final host = u.host.toLowerCase();
  if (!host.contains('youtube.com') && host != 'youtu.be') {
    return null;
  }
  if (u.path.startsWith('/embed/')) {
    final segs = u.pathSegments.where((e) => e.isNotEmpty).toList();
    if (segs.isNotEmpty && segs[0] == 'embed' && segs.length > 1) {
      return segs[1];
    }
  }
  final v = u.queryParameters['v'];
  if (v != null && v.isNotEmpty) {
    return v;
  }
  if (host == 'youtu.be' || host == 'www.youtu.be') {
    return u.pathSegments.isNotEmpty ? u.pathSegments.first : null;
  }
  if (u.pathSegments.length >= 2 && u.pathSegments[0] == 'shorts') {
    return u.pathSegments[1];
  }
  if (u.path.contains('/live/')) {
    final seg = u.path.split('/').where((e) => e.isNotEmpty).toList();
    final i = seg.indexOf('live');
    if (i >= 0 && i + 1 < seg.length) {
      return seg[i + 1];
    }
  }
  return null;
}

String youtubeThumbnailHqById(String videoId) =>
    'https://img.youtube.com/vi/${Uri.encodeComponent(videoId)}/hqdefault.jpg';

/// Chuẩn hóa URL phát: YouTube dạng xem thường → `/embed/...` để nhúng iframe hợp lệ.
String normalizeForVideoEmbed(String raw) {
  var t = raw.trim();
  if (t.isEmpty) return t;
  final u = Uri.tryParse(t);
  if (u == null) return t;
  final host = u.host.toLowerCase();
  if (!host.contains('youtube.com') && host != 'youtu.be') {
    return t;
  }
  if (u.path.startsWith('/embed/')) {
    return t;
  }
  // https://www.youtube.com/watch?v=ID
  final v = u.queryParameters['v'];
  if (v != null && v.isNotEmpty) {
    return 'https://www.youtube.com/embed/${Uri.encodeComponent(v)}?rel=0';
  }
  // youtu.be/ID
  if (host == 'youtu.be' || host == 'www.youtu.be') {
    final id = u.pathSegments.isNotEmpty ? u.pathSegments.first : '';
    if (id.isNotEmpty) {
      return 'https://www.youtube.com/embed/${Uri.encodeComponent(id)}?rel=0';
    }
  }
  // /shorts/ID
  final shorts = u.pathSegments.length >= 2 && u.pathSegments[0] == 'shorts' ? u.pathSegments[1] : '';
  if (shorts.isNotEmpty) {
    return 'https://www.youtube.com/embed/${Uri.encodeComponent(shorts)}?rel=0';
  }
  // live/...
  if (u.path.contains('/live/')) {
    final seg = u.path.split('/').where((e) => e.isNotEmpty).toList();
    final i = seg.indexOf('live');
    if (i >= 0 && i + 1 < seg.length) {
      return 'https://www.youtube.com/embed/${Uri.encodeComponent(seg[i + 1])}?rel=0';
    }
  }
  return t;
}
