import 'picked_file_bytes.dart';
import 'web_file_picker_io.dart' if (dart.library.html) 'web_file_picker_web.dart';

export 'picked_file_bytes.dart';

/// Chọn 1 file, trả bytes + filename. Mọi nền tảng dùng [file_picker] (kể cả **web** — tránh race dart:html).
Future<PickedFileBytes?> pickSingleFileBytes({
  required List<String> acceptMimeTypes,
}) {
  return pickSingleFileBytesImpl(acceptMimeTypes: acceptMimeTypes);
}
