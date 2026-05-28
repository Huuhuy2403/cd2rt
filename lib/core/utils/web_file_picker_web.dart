// Web: **không dùng dart:html** (race onFocus/onChange). Dùng cùng [file_picker] như mobile —
// implementation plugin xử lý hộp thoại chọn file đúng trên từng trình duyệt.
//
// Lưu ý: không import dart:io — không tồn tại trên web.

import 'package:file_picker/file_picker.dart';

import 'picked_file_bytes.dart';

FileType _inferFileType(List<String> acceptMimeTypes) {
  var hasImage = false;
  var hasVideo = false;
  for (final m in acceptMimeTypes) {
    final l = m.toLowerCase();
    if (l.contains('image')) {
      hasImage = true;
    }
    if (l.contains('video')) {
      hasVideo = true;
    }
  }
  if (hasVideo && !hasImage) {
    return FileType.video;
  }
  if (hasImage && !hasVideo) {
    return FileType.image;
  }
  return FileType.any;
}

Future<PickedFileBytes?> pickSingleFileBytesImpl({
  required List<String> acceptMimeTypes,
}) async {
  final t = _inferFileType(acceptMimeTypes);
  final res = await FilePicker.platform.pickFiles(
    type: t,
    withData: true,
    allowMultiple: false,
  );
  if (res == null || res.files.isEmpty) {
    return null;
  }
  final f = res.files.first;
  final bytes = f.bytes;
  if (bytes == null) {
    // Trên web cần withData: true; nếu vẫn null thì không đọc được
    return null;
  }
  final name = f.name;
  if (name.isEmpty) {
    return null;
  }
  return PickedFileBytes(
    filename: name,
    bytes: List<int>.from(bytes),
  );
}
