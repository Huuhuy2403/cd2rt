import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/admin_local_upload_path.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/web_file_picker.dart';
import '../../../data/remote/xemphim_api_client.dart';
import '../../../data/repositories/vsmov_repository.dart';
import '../../../shared/widgets/admin_compact_header.dart';
import '../../../shared/widgets/admin_media_field.dart';
import '../../../shared/widgets/admin_scaffold.dart';
import '../../../shared/widgets/admin_shell.dart';

/// Tạo / sửa phim. Poster / video: URL đầy đủ hoặc `/files/...`. Video: MP4, hoặc link YouTube (dạng xem hoặc youtu.be).
class AdminMovieFormScreen extends StatefulWidget {
  const AdminMovieFormScreen({super.key, this.editSlug});

  final String? editSlug;

  @override
  State<AdminMovieFormScreen> createState() => _AdminMovieFormScreenState();
}

class _AdminMovieFormScreenState extends State<AdminMovieFormScreen> {
  final _form = GlobalKey<FormState>();
  final _ten = TextEditingController();
  final _slug = TextEditingController();
  final _moTa = TextEditingController();
  final _nam = TextEditingController();
  final _phut = TextEditingController();
  final _chat = TextEditingController();
  final _qg = TextEditingController();
  final _daoDien = TextEditingController();
  final _poster = TextEditingController();
  final _backdrop = TextEditingController();
  final _video = TextEditingController();
  final _doTuoi = TextEditingController();
  final _diem = TextEditingController();

  String _loai = 'single';
  int? _movieId;
  var _loading = false;
  var _boot = true;
  String? _err;
  List<Map<String, dynamic>> _theLoai = const [];
  final Set<int> _selTheLoai = {};
  final List<Map<String, dynamic>> _cast = [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _ten.dispose();
    _slug.dispose();
    _moTa.dispose();
    _nam.dispose();
    _phut.dispose();
    _chat.dispose();
    _qg.dispose();
    _daoDien.dispose();
    _poster.dispose();
    _backdrop.dispose();
    _video.dispose();
    _doTuoi.dispose();
    _diem.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final api = context.read<XemphimApiClient>();
    final repo = context.read<VsmovRepository>();
    try {
      final tl = await api.getJson('/api/the-loai');
      final d = tl['data'];
      if (d is List) {
        _theLoai = d
            .whereType<Map>()
            .map(
              (e) => Map<String, dynamic>.from(
                e.map((k, v) => MapEntry(k.toString(), v)),
              ),
            )
            .toList();
      } else if (d is Map && d['items'] is List) {
        for (final e in d['items'] as List) {
          if (e is Map) {
            _theLoai = [
              ..._theLoai,
              Map<String, dynamic>.from(
                e.map((k, v) => MapEntry(k.toString(), v)),
              ),
            ];
          }
        }
      }
    } catch (_) {}
    if (widget.editSlug != null && widget.editSlug!.isNotEmpty) {
      try {
        // Bắt buộc lấy từ server: cache chi tiết dùng cho trang xem, không invalidate khi lưu admin → cũ.
        final d = await repo.fetchMovieDetail(
          widget.editSlug!,
          forceRefresh: true,
        );
        _movieId = d.item.id;
        _ten.text = d.item.name;
        _slug.text = d.item.slug;
        _moTa.text = d.content;
        _nam.text = '${d.item.year}';
        final t = d.time.replaceAll(RegExp(r'[^0-9]'), '');
        if (t.isNotEmpty) {
          _phut.text = t;
        }
        _chat.text = d.quality;
        _qg.text = d.item.countryName ?? '';
        if (d.director.isNotEmpty) {
          _daoDien.text = d.director.join(', ');
        }
        _loai = d.type == 'series' ? 'series' : 'single';
        _doTuoi.text = d.ageRating ?? '';
        _diem.text = d.item.voteAverage ?? '';
        _poster.text = d.item.posterUrl;
        _backdrop.text = d.item.backdropUrl;
        if (d.embedLinks.isNotEmpty) {
          _video.text = d.embedLinks.first.linkEmbed;
        }
        _cast
          ..clear()
          ..addAll(
            d.actors
                .map(
                  (a) => <String, dynamic>{
                    'name': a.name,
                    if ((a.avatarUrl ?? '').trim().isNotEmpty)
                      'path': _pathForApi(a.avatarUrl!.trim(), 'actors'),
                    if ((a.character ?? '').trim().isNotEmpty)
                      'nameInMovie': a.character!.trim(),
                  },
                )
                .toList(),
          );
        for (final c in d.category) {
          _selTheLoai.add(c.id);
        }
      } catch (e) {
        _err = e.toString();
      }
    }
    if (mounted) {
      setState(() {
        _boot = false;
      });
    }
  }

  String _pathForApi(String s, String filesSubdir) {
    return pathForApiWithUploadHeal(
      s,
      filesSubdir,
      apiBase: ApiConstants.resolvedApiBase,
    );
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _loading = true;
      _err = null;
    });
    final api = context.read<XemphimApiClient>();
    final slugNewDraft = _slug.text.trim();
    final expectedPosterRel = _pathForApi(_poster.text, 'posters');
    final expectedBackdropRel = _pathForApi(_backdrop.text, 'backdrops');
    final expectedVideoRel = _pathForApi(_video.text, 'videos');
    final body = <String, dynamic>{
      'ten': _ten.text.trim(),
      if (_slug.text.trim().isNotEmpty) 'slug': _slug.text.trim(),
      'mo_ta': _moTa.text,
      'nam_phat_hanh': int.tryParse(_nam.text) ?? 0,
      'thoi_luong_phut': int.tryParse(_phut.text) ?? 0,
      'chat_luong': _chat.text.trim(),
      'loai': _loai,
      'quoc_gia': _qg.text.trim(),
      'dao_dien': _daoDien.text.trim(),
      'duong_dan_poster': expectedPosterRel,
      'duong_dan_backdrop': expectedBackdropRel,
      'duong_dan_video': expectedVideoRel,
      if (_doTuoi.text.trim().isNotEmpty) 'do_tuoi': _doTuoi.text.trim(),
      if (_diem.text.trim().isNotEmpty) 'diem_danh_gia': _diem.text.trim(),
      'the_loai_ids': _selTheLoai.toList(),
      'dien_vien': _cast
          .where((e) => (e['name']?.toString().trim() ?? '').isNotEmpty)
          .map(
            (e) => <String, dynamic>{
              'name': e['name']?.toString().trim(),
              if ((e['path']?.toString().trim() ?? '').isNotEmpty)
                'path': _pathForApi(e['path']?.toString() ?? '', 'actors'),
              if ((e['nameInMovie']?.toString().trim() ?? '').isNotEmpty)
                'nameInMovie': e['nameInMovie']?.toString().trim(),
            },
          )
          .toList(),
    };
    try {
      if (_movieId == null) {
        await api.postJson('/api/admin/movies', data: body);
      } else {
        await api.putJson('/api/admin/movies/$_movieId', data: body);
      }
      // Verify ngay sau khi lưu để bắt trường hợp gọi nhầm server/port hoặc DB không ghi.
      final slugToVerify =
          _slug.text.trim().isNotEmpty ? _slug.text.trim() : slugNewDraft;
      if (slugToVerify.isNotEmpty) {
        final j = await api.getJson('/api/phim/${Uri.encodeComponent(slugToVerify)}');
        final mv = j['movie'];
        if (mv is Map) {
          final m = Map<String, dynamic>.from(
            mv.map((k, v) => MapEntry(k.toString(), v)),
          );
          final posterUrl = (m['poster_url'] ?? '').toString();
          final backdropUrl = (m['backdrop_url'] ?? '').toString();
          final okPoster =
              expectedPosterRel.isEmpty || posterUrl.contains(expectedPosterRel);
          final okBackdrop = expectedBackdropRel.isEmpty ||
              backdropUrl.contains(expectedBackdropRel);
          if (!okPoster || !okBackdrop) {
            throw StateError(
              'Lưu xong nhưng server vẫn trả dữ liệu cũ.\n'
              'API_BASE=${ApiConstants.apiBase}\n'
              'Poster kỳ vọng: $expectedPosterRel\n'
              'Poster server: $posterUrl\n'
              'Backdrop kỳ vọng: $expectedBackdropRel\n'
              'Backdrop server: $backdropUrl',
            );
          }
        }
      }
      if (!mounted) {
        return;
      }
      final repo = context.read<VsmovRepository>();
      // Xóa cache chi tiết + danh sách mới: trang chủ / mở lại sửa thấy poster & video mới
      final slugOld = widget.editSlug?.trim();
      final slugNew = _slug.text.trim();
      repo.invalidateMovieDetails({
        if (slugOld != null && slugOld.isNotEmpty) slugOld,
        if (slugNew.isNotEmpty) slugNew,
      });
      repo.clearLatestCache();
      if (mounted) {
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _err = e is StateError ? e.message : e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (!auth.isAdmin) {
      return AdminScaffold(
        title: 'Biên tập phim',
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      size: 40,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chỉ tài khoản quản trị mới chỉnh sửa phim.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => context.push(AppRoutes.auth),
                      child: const Text('Đi tới đăng nhập'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (_boot) {
      return const AdminShell(
        title: 'Đang tải…',
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }
    final pad = AppLayout.pagePaddingForWidth(MediaQuery.sizeOf(context).width);
    return AdminShell(
      title: _movieId == null ? 'Thêm phim' : 'Sửa phim',
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: AdminCompactHeader(
                  title: _movieId == null ? 'Thêm phim' : 'Sửa phim',
                  subtitle:
                      'Mỗi mục poster / backdrop / phát: dán link (URL) hoặc tải file từ máy (web) — server lưu dạng /files/...; video còn có thể dán YouTube.',
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: AppTheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_err != null) ...[
                            Text(
                              _err!,
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _ten,
                            decoration: const InputDecoration(
                              labelText: 'Tên phim *',
                            ),
                            validator: (s) => (s == null || s.trim().isEmpty)
                                ? 'Bắt buộc'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _slug,
                            decoration: const InputDecoration(
                              labelText: 'Slug (tuỳ chọn, để trống tự tạo)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _moTa,
                            decoration: const InputDecoration(
                              labelText: 'Mô tả (HTML/ text)',
                            ),
                            minLines: 3,
                            maxLines: 8,
                          ),
                          const SizedBox(height: 16),
                          _CastEditor(
                            cast: _cast,
                            onChanged: () => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _nam,
                                  decoration: const InputDecoration(
                                    labelText: 'Năm phát hành',
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _phut,
                                  decoration: const InputDecoration(
                                    labelText: 'Thời lượng (phút)',
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _chat,
                                  decoration: const InputDecoration(
                                    labelText: 'Chất lượng (ví dụ FHD)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _loai,
                                  decoration: const InputDecoration(
                                    labelText: 'Dạng',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'single',
                                      child: Text('Phim lẻ'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'series',
                                      child: Text('Phim bộ'),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _loai = v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _qg,
                            decoration: const InputDecoration(
                              labelText: 'Quốc gia',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _daoDien,
                            decoration: const InputDecoration(
                              labelText: 'Đạo diễn (phân tách bằng dấu phẩy)',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Thể loại',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: _theLoai.map((e) {
                              final id = e['id'] is int
                                  ? e['id'] as int
                                  : int.tryParse('${e['id']}') ?? 0;
                              final name = e['name']?.toString() ?? '';
                              final on = _selTheLoai.contains(id);
                              return FilterChip(
                                label: Text(name),
                                selected: on,
                                onSelected: (v) {
                                  setState(() {
                                    if (v) {
                                      _selTheLoai.add(id);
                                    } else {
                                      _selTheLoai.remove(id);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          AdminMediaField(
                            controller: _poster,
                            label: 'Poster',
                            hintText: 'URL ảnh ngoài hoặc /files/posters/...',
                            helperText:
                                'Dán liên kết, hoặc bấm Tải lên (ảnh) — ô chỉ còn đường dẫn mới; bên dưới xem trước ảnh.',
                            uploadKind: 'poster',
                            acceptMimeTypes: const ['image/*'],
                            previewMode: AdminMediaPreviewMode.image,
                          ),
                          const SizedBox(height: 12),
                          AdminMediaField(
                            controller: _backdrop,
                            label: 'Backdrop',
                            hintText: 'URL ảnh ngoài hoặc /files/backdrops/...',
                            helperText:
                                'Dán liên kết, hoặc bấm Tải lên (ảnh) — ô chỉ còn đường dẫn mới; bên dưới xem trước ảnh.',
                            uploadKind: 'backdrop',
                            acceptMimeTypes: const ['image/*'],
                            previewMode: AdminMediaPreviewMode.image,
                          ),
                          const SizedBox(height: 12),
                          AdminMediaField(
                            controller: _video,
                            label: 'Nguồn phát (video/YouTube)',
                            minLines: 1,
                            maxLines: 3,
                            hintText:
                                'https://www.youtube.com/...  hoặc youtu.be/...  hoặc /files/videos/...',
                            helperText:
                                'Dán YouTube/URL MP4 hoặc tải file — ô cập nhật theo nguồn mới; bên dưới xem thumbnail / thử phát file.',
                            uploadKind: 'video',
                            acceptMimeTypes: const [
                              'video/*',
                              'video/mp4',
                            ],
                            previewMode: AdminMediaPreviewMode.video,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _doTuoi,
                                  decoration: const InputDecoration(
                                    labelText: 'Nhãn tuổi (tuỳ chọn)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _diem,
                                  decoration: const InputDecoration(
                                    labelText: 'Điểm (tuỳ chọn)',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _loading ? null : _save,
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Lưu'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CastEditor extends StatelessWidget {
  const _CastEditor({required this.cast, required this.onChanged});

  final List<Map<String, dynamic>> cast;
  final VoidCallback onChanged;

  Future<void> _openEditor(BuildContext context, {int? index}) async {
    final initial = (index != null && index >= 0 && index < cast.length)
        ? cast[index]
        : null;
    final r = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CastEditDialog(initial: initial),
    );
    if (r == null) return;
    if (index == null) {
      cast.add(r);
    } else {
      cast[index] = r;
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Dàn diễn viên',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () => _openEditor(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Thêm'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (cast.isEmpty)
              Text(
                'Chưa có diễn viên.',
                style: TextStyle(
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9),
                ),
              )
            else
              ...List.generate(cast.length, (i) {
                final a = cast[i];
                final name = (a['name'] ?? '').toString();
                final role = (a['nameInMovie'] ?? '').toString();
                final img = (a['path'] ?? '').toString();
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: img.isEmpty
                          ? Container(color: AppTheme.surfaceContainer)
                          : Image.network(
                              img,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  Container(color: AppTheme.surfaceContainer),
                            ),
                    ),
                  ),
                  title: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: role.trim().isEmpty
                      ? null
                      : Text(
                          role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Sửa',
                        onPressed: () => _openEditor(context, index: i),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Xoá',
                        onPressed: () {
                          cast.removeAt(i);
                          onChanged();
                        },
                        icon: const Icon(Icons.close, color: Colors.redAccent),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _CastEditDialog extends StatefulWidget {
  const _CastEditDialog({this.initial});
  final Map<String, dynamic>? initial;

  @override
  State<_CastEditDialog> createState() => _CastEditDialogState();
}

class _CastEditDialogState extends State<_CastEditDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _path;
  var _uploading = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial ?? const {};
    _name = TextEditingController(text: (i['name'] ?? '').toString());
    _role = TextEditingController(text: (i['nameInMovie'] ?? '').toString());
    _path = TextEditingController(text: (i['path'] ?? '').toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _path.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    setState(() => _uploading = true);
    try {
      final picked = await pickSingleFileBytes(
        acceptMimeTypes: const ['image/*'],
      );
      if (picked == null) return;
      final api = context.read<XemphimApiClient>();
      final j = await api.uploadFileBytes(
        kind: 'actors',
        filename: picked.filename,
        bytes: picked.bytes,
      );
      final f = j['file'];
      if (f is Map) {
        final p = f['path']?.toString() ?? '';
        if (p.isNotEmpty) _path.text = p;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload ảnh thất bại: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    context.pop(<String, dynamic>{
      'name': _name.text.trim(),
      if (_path.text.trim().isNotEmpty) 'path': _path.text.trim(),
      if (_role.text.trim().isNotEmpty) 'nameInMovie': _role.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Diễn viên trong phim'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Tên *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nhập tên' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _role,
                  decoration: const InputDecoration(
                    labelText: 'Vai diễn',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _path,
                        decoration: const InputDecoration(
                          labelText: 'Ảnh (/files/actors/...)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _uploading ? null : _pickAndUpload,
                      icon: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload, size: 18),
                      label: const Text('Upload'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('Huỷ')),
        FilledButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}
