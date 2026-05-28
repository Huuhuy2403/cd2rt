import 'dart:io' show File;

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
  var bytes = f.bytes;
  if (bytes == null) {
    final path = f.path;
    if (path != null && path.isNotEmpty) {
      try {
        bytes = await File(path).readAsBytes();
      } catch (_) {
        return null;
      }
    } else {
      return null;
    }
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
