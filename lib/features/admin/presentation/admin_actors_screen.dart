import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/web_file_picker.dart';
import '../../../data/remote/xemphim_api_client.dart';
import '../../../shared/widgets/admin_compact_header.dart';
import '../../../shared/widgets/admin_scaffold.dart';
import '../../../shared/widgets/admin_shell.dart';
import '../../../shared/widgets/app_cached_image.dart';

class AdminActorsScreen extends StatefulWidget {
  const AdminActorsScreen({super.key});

  @override
  State<AdminActorsScreen> createState() => _AdminActorsScreenState();
}

class _AdminActorsScreenState extends State<AdminActorsScreen> {
  final _q = TextEditingController();
  List<Map<String, dynamic>> _items = const [];
  String? _err;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final api = context.read<XemphimApiClient>();
      final j = await api.getJson('/api/admin/actors', {
        'limit': '200',
        'page': '1',
        if (_q.text.trim().isNotEmpty) 'q': _q.text.trim(),
      });
      final it = j['items'];
      final list = <Map<String, dynamic>>[];
      if (it is List) {
        for (final e in it) {
          if (e is Map) {
            list.add(Map<String, dynamic>.from(e.map((k, v) => MapEntry(k.toString(), v))));
          }
        }
      }
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _err = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openEditor({Map<String, dynamic>? initial}) async {
    final r = await showDialog<_ActorEditResult>(
      context: context,
      builder: (_) => _ActorEditDialog(initial: initial),
    );
    if (r == null) return;
    try {
      final api = context.read<XemphimApiClient>();
      if (r.id == null) {
        await api.postJson('/api/admin/actors', data: r.body);
      } else {
        await api.putJson('/api/admin/actors/${r.id}', data: r.body);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi lưu diễn viên: $e')),
      );
    }
  }

  Future<void> _deleteActor(Map<String, dynamic> a) async {
    final id = a['id'];
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xoá diễn viên'),
        content: Text('Bạn chắc chắn muốn xoá “${a['ten'] ?? a['name'] ?? ''}”?'),
        actions: [
          TextButton(onPressed: () => context.pop(false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => context.pop(true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final api = context.read<XemphimApiClient>();
      await api.delete('/api/admin/actors/$id');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xoá: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (!auth.isAdmin) {
      return AdminScaffold(
        title: 'Diễn viên (admin)',
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline, size: 40, color: AppTheme.primary),
                    const SizedBox(height: 12),
                    Text(
                      'Chỉ tài khoản quản trị mới quản lý diễn viên tại đây.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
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

    final pad = AppLayout.pagePaddingForWidth(MediaQuery.sizeOf(context).width);
    return AdminShell(
      title: 'Diễn viên',
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminCompactHeader(
                      title: 'Diễn viên',
                      subtitle: 'Ảnh có thể lưu dưới dạng /files/actors/... trên server. Tìm theo tên, thêm / sửa / xoá.',
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Thêm diễn viên'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Làm mới'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 12, pad.right, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: TextField(
                  controller: _q,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Tìm theo tên (Enter)…',
                    prefixIcon: const Icon(Icons.search, color: AppTheme.onSurfaceVariant),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.35)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.35)),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search, color: AppTheme.primary),
                      onPressed: _load,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
            )
          else if (_err != null)
            SliverToBoxAdapter(
              child: Center(
                child: Text('Lỗi: $_err', style: const TextStyle(color: Colors.redAccent)),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                    child: _ActorsTable(items: _items, onEdit: _openEditor, onDelete: _deleteActor),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _ActorsTable extends StatelessWidget {
  const _ActorsTable({required this.items, required this.onEdit, required this.onDelete});

  final List<Map<String, dynamic>> items;
  final Future<void> Function({Map<String, dynamic>? initial}) onEdit;
  final Future<void> Function(Map<String, dynamic> a) onDelete;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        'Chưa có diễn viên. Thêm thủ công hoặc dùng import mẫu từ server (tải cast + ảnh).',
        style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9), height: 1.5),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(AppTheme.surfaceContainer.withValues(alpha: 0.4)),
          columns: const [
            DataColumn(label: Text('Ảnh')),
            DataColumn(label: Text('Tên')),
            DataColumn(label: Text('Slug')),
            DataColumn(label: Text('Hành động')),
          ],
          rows: items.map((a) {
            final img = (a['path'] ?? a['duong_dan_anh'] ?? '').toString();
            final name = (a['ten'] ?? a['name'] ?? '').toString();
            final slug = (a['slug'] ?? '').toString();
            return DataRow(
              cells: [
                DataCell(
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: img.isEmpty
                          ? Container(color: AppTheme.surfaceContainer)
                          : AppCachedImage(
                              imageUrl: img,
                              fit: BoxFit.cover,
                              memCacheWidth: 112,
                              error: ColoredBox(color: AppTheme.surfaceContainer),
                            ),
                    ),
                  ),
                ),
                DataCell(Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(SelectableText(slug)),
                DataCell(
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Sửa',
                        onPressed: () => onEdit(initial: a),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Xoá',
                        onPressed: () => onDelete(a),
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _ActorEditDialog extends StatefulWidget {
  const _ActorEditDialog({this.initial});

  final Map<String, dynamic>? initial;

  @override
  State<_ActorEditDialog> createState() => _ActorEditDialogState();
}

class _ActorEditDialogState extends State<_ActorEditDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _ten;
  late final TextEditingController _slug;
  late final TextEditingController _anh;
  late final TextEditingController _bio;
  var _uploading = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial ?? const {};
    _ten = TextEditingController(text: (i['ten'] ?? i['name'] ?? '').toString());
    _slug = TextEditingController(text: (i['slug'] ?? '').toString());
    _anh = TextEditingController(text: (i['duong_dan_anh'] ?? i['path'] ?? '').toString());
    _bio = TextEditingController(text: (i['gioi_thieu'] ?? '').toString());
  }

  @override
  void dispose() {
    _ten.dispose();
    _slug.dispose();
    _anh.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    setState(() => _uploading = true);
    try {
      final picked = await pickSingleFileBytes(acceptMimeTypes: const ['image/*']);
      if (picked == null) return;
      final api = context.read<XemphimApiClient>();
      final j = await api.uploadFileBytes(kind: 'actors', filename: picked.filename, bytes: picked.bytes);
      final f = j['file'];
      if (f is Map) {
        final p = f['path']?.toString() ?? '';
        if (p.isNotEmpty) {
          _anh.text = p;
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload ảnh thất bại: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final body = <String, dynamic>{
      'ten': _ten.text.trim(),
      if (_slug.text.trim().isNotEmpty) 'slug': _slug.text.trim(),
      if (_anh.text.trim().isNotEmpty) 'duong_dan_anh': _anh.text.trim(),
      if (_bio.text.trim().isNotEmpty) 'gioi_thieu': _bio.text.trim(),
    };
    final id = widget.initial?['id'];
    context.pop(_ActorEditResult(id: id is int ? id : int.tryParse('$id'), body: body));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'Sửa diễn viên' : 'Thêm diễn viên'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _ten,
                  decoration: const InputDecoration(labelText: 'Tên', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nhập tên' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _slug,
                  decoration: const InputDecoration(labelText: 'Slug (tuỳ chọn)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _anh,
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
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.upload, size: 18),
                      label: const Text('Upload'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  decoration: const InputDecoration(labelText: 'Giới thiệu', border: OutlineInputBorder()),
                  minLines: 3,
                  maxLines: 8,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('Huỷ')),
        FilledButton(onPressed: _submit, child: const Text('Lưu')),
      ],
    );
  }
}

class _ActorEditResult {
  const _ActorEditResult({required this.id, required this.body});
  final int? id;
  final Map<String, dynamic> body;
}

