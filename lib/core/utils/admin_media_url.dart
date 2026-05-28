import '../constants/api_constants.dart';
import 'admin_local_upload_path.dart';

/// Đường dẫn tuyệt đối để tải ảnh/video trên form admin (ô thường là `/files/...` hoặc URL ngoài).
/// [filesSubdir] dùng để sửa tên file `f_...` thiếu thư mục (cùng logic máy chủ khi lưu).
String adminMediaAbsoluteUrl(
  String raw, {
  String? filesSubdir,
}) {
  var t = raw.trim();
  if (t.isEmpty) {
    return '';
  }
  if (t.startsWith('//')) {
    t = 'https:$t';
  }
  if (t.startsWith('http://') || t.startsWith('https://')) {
    final b = ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), '');
    if (t.startsWith(b) || isUrlSameApiFilesOrigin(t, ApiConstants.apiBase)) {
      t = Uri.parse(t).path;
    } else {
      return t;
    }
  } else {
    t = t.startsWith('/') ? t : '/$t';
  }
  if (filesSubdir != null) {
    t = healBareUploadPath(t, filesSubdir);
  }
  final b = ApiConstants.resolvedApiBase.replaceAll(RegExp(r'/$'), '');
  return '$b$t';
}
