import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/utils/admin_media_url.dart';
import '../../core/utils/video_embed_url.dart';
import '../../core/utils/web_file_picker.dart';
import '../../data/remote/xemphim_api_client.dart';

/// Cách xem trước bên dưới ô nhập.
enum AdminMediaPreviewMode {
  /// Chỉ ô text + tải lên.
  none,

  /// Ảnh (poster, backdrop, …).
  image,

  /// Video: YouTube = thumbnail; MP4 trên server = Chewie gọn.
  video,
}

/// Ô nhập URL/đường dẫn + nút tải lên; sau khi tải **thay toàn bộ** nội dung bằng `/files/...` và có thể [previewMode] xem trước.
class AdminMediaField extends StatefulWidget {
  const AdminMediaField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    required this.uploadKind,
    required this.acceptMimeTypes,
    this.minLines = 1,
    this.maxLines = 1,
    this.previewMode = AdminMediaPreviewMode.none,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final String uploadKind;
  final List<String> acceptMimeTypes;
  final int minLines;
  final int maxLines;
  final AdminMediaPreviewMode previewMode;

  @override
  State<AdminMediaField> createState() => _AdminMediaFieldState();
}

class _AdminMediaFieldState extends State<AdminMediaField> {
  var _uploading = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AdminMediaField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickAndUpload() async {
    setState(() => _uploading = true);
    try {
      final picked = await pickSingleFileBytes(
        acceptMimeTypes: widget.acceptMimeTypes,
      );
      if (picked == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Chưa chọn file hoặc bạn đã hủy hộp thoại chọn file.'),
            ),
          );
        }
        return;
      }
      if (!mounted) {
        return;
      }
      final api = context.read<XemphimApiClient>();
      final j = await api.uploadFileBytes(
        kind: widget.uploadKind,
        filename: picked.filename,
        bytes: picked.bytes,
      );
      final f = j['file'];
      if (f is Map) {
        final p = f['path']?.toString() ?? '';
        if (p.isNotEmpty) {
          // Thay toàn bộ nội dung ô (bỏ link cũ), đảm bảo UI cập nhật trên cả web.
          widget.controller.value = TextEditingValue(
            text: p,
            selection: TextSelection.collapsed(offset: p.length),
          );
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Tải lên thành công. Đường dẫn: $p'),
                backgroundColor: Colors.green.shade800,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Máy chủ không trả đường dẫn file.')),
            );
          }
        }
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Tải lên thất bại: $e')));
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: widget.controller,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                decoration: InputDecoration(
                  labelText: widget.label,
                  hintText: widget.hintText,
                  helperText: widget.helperText,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: FilledButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                icon: _uploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file, size: 18),
                label: const Text('Tải lên'),
              ),
            ),
          ],
        ),
        if (widget.previewMode == AdminMediaPreviewMode.image) ...[
          const SizedBox(height: 8),
          _AdminImagePreview(
            text: widget.controller.text,
            filesSubdir: _filesSubdirForKind(widget.uploadKind),
          ),
        ],
        if (widget.previewMode == AdminMediaPreviewMode.video) ...[
          const SizedBox(height: 8),
          _AdminVideoPreviewBox(
            text: widget.controller.text,
            filesSubdir: _filesSubdirForKind(widget.uploadKind),
          ),
        ],
      ],
    );
  }
}

String _filesSubdirForKind(String uploadKind) {
  final k = uploadKind.trim().toLowerCase();
  if (k == 'poster' || k == 'posters') {
    return 'posters';
  }
  if (k == 'backdrop' || k == 'backdrops') {
    return 'backdrops';
  }
  if (k == 'video' || k == 'videos') {
    return 'videos';
  }
  if (k == 'actor' || k == 'actors') {
    return 'actors';
  }
  return 'misc';
}

class _AdminImagePreview extends StatelessWidget {
  const _AdminImagePreview({required this.text, required this.filesSubdir});

  final String text;
  final String filesSubdir;

  @override
  Widget build(BuildContext context) {
    final abs = adminMediaAbsoluteUrl(
      text,
      filesSubdir: filesSubdir,
    );
    if (abs.isEmpty) {
      return _previewChrome(
        child: Text(
          'Chưa có ảnh — dán URL hoặc tải lên.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      );
    }
    return _previewChrome(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: Image.network(
            abs,
            fit: BoxFit.contain,
            errorBuilder: (context, err, st) => Row(
              children: [
                Icon(Icons.broken_image_outlined, color: Colors.grey.shade500),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Không tải được ảnh. Kiểm tra URL / CORS / server.\n$abs\n$err',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ),
              ],
            ),
            loadingBuilder: (context, child, progress) {
              if (progress == null) {
                return child;
              }
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AdminVideoPreviewBox extends StatelessWidget {
  const _AdminVideoPreviewBox({required this.text, required this.filesSubdir});

  final String text;
  final String filesSubdir;

  @override
  Widget build(BuildContext context) {
    final t = text.trim();
    if (t.isEmpty) {
      return _previewChrome(
        child: Text(
          'Chưa có nguồn phát — dán YouTube/URL MP4 hoặc tải lên file.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      );
    }

    final yt = youtubeVideoIdFromUrl(t);
    if (yt != null) {
      final thumb = youtubeThumbnailHqById(yt);
      return _previewChrome(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.ondemand_video, size: 18),
                SizedBox(width: 6),
                Text('Xem trước (YouTube)', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                thumb,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, err, st) => Text('Không tải thumbnail: $err'),
              ),
            ),
          ],
        ),
      );
    }

    final abs = adminMediaAbsoluteUrl(
      t,
      filesSubdir: filesSubdir,
    );
    final lower = abs.toLowerCase();
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.webm') ||
        lower.contains('/files/videos/') ||
        lower.contains('/videos/')) {
      return _previewChrome(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.movie_outlined, size: 18),
                SizedBox(width: 6),
                Text('Xem trước (file trên server)', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            _AdminInlineMp4Preview(url: abs),
          ],
        ),
      );
    }

    return _previewChrome(
      child: Text(
        'Dán YouTube, hoặc URL / đường dẫn tới file video (ví dụ /files/videos/...). Hiện tại: $t',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 13,
        ),
      ),
    );
  }
}

Widget _previewChrome({required Widget child}) {
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.grey.shade300),
      color: Colors.grey.shade50,
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: child,
    ),
  );
}

class _AdminInlineMp4Preview extends StatefulWidget {
  const _AdminInlineMp4Preview({required this.url});

  final String url;

  @override
  State<_AdminInlineMp4Preview> createState() => _AdminInlineMp4PreviewState();
}

class _AdminInlineMp4PreviewState extends State<_AdminInlineMp4Preview> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant _AdminInlineMp4Preview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _disposeC();
      _loadError = null;
      _init();
    }
  }

  void _init() {
    _loadError = null;
    _video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _video!
        .initialize()
        .then((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _chewie = ChewieController(
          videoPlayerController: _video!,
          autoPlay: false,
          looping: false,
          showControls: true,
          aspectRatio: _video!.value.aspectRatio,
        );
      });
    })
        .catchError((Object e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
        });
      }
    });
  }

  void _disposeC() {
    _chewie?.dispose();
    _video?.dispose();
    _chewie = null;
    _video = null;
  }

  @override
  void dispose() {
    _disposeC();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return Text(
        'Không mở được video: $_loadError',
        style: TextStyle(color: Colors.red.shade800, fontSize: 12),
      );
    }
    if (_chewie == null) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return SizedBox(
      height: 220,
      child: Chewie(controller: _chewie!),
    );
  }
}
