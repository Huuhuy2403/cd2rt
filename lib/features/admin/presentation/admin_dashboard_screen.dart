import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/remote/xemphim_api_client.dart';
import '../../../shared/widgets/admin_compact_header.dart';
import '../../../shared/widgets/admin_movie_admin_tile.dart';
import '../../../shared/widgets/admin_scaffold.dart';
import '../../../shared/widgets/admin_shell.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<dynamic> _items = const [];
  String? _err;
  var _loading = true;
  final _q = TextEditingController();

  int? _nPhim;
  int? _nDv;
  int? _nTl;
  int? _nTk;
  int? _nAdm;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  int _crossAxisCount(double w) {
    if (w >= 1200) return 4;
    if (w >= 880) return 3;
    if (w >= 520) return 2;
    return 1;
  }

  Future<void> _loadStats() async {
    final c = context.read<XemphimApiClient>();
    try {
      final j = await c.getJson('/api/admin/stats');
      if (!mounted) return;
      setState(() {
        _nPhim = (j['phim'] as num?)?.toInt();
        _nDv = (j['dien_vien'] as num?)?.toInt();
        _nTl = (j['the_loai'] as num?)?.toInt();
        _nTk = (j['tai_khoan'] as num?)?.toInt();
        _nAdm = (j['tai_khoan_admin'] as num?)?.toInt();
      });
    } catch (_) {
      /* thống kê phụ */
    }
  }

  Future<void> _loadMovies() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final c = context.read<XemphimApiClient>();
      final q = _q.text.trim();
      final j = await c.getJson('/api/movies', {
        'limit': '200',
        'page': '1',
        if (q.isNotEmpty) 'q': q,
      });
      final it = j['items'];
      if (!mounted) return;
      setState(() {
        _items = it is List<dynamic> ? it : const [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadAll() async {
    final auth = context.read<AuthController>();
    if (!auth.isAdmin) {
      setState(() => _loading = false);
      return;
    }
    await _loadStats();
    await _loadMovies();
  }

  Future<void> _confirmDelete(int id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa phim?'),
        content: Text('Xóa «$name» khỏi cơ sở dữ liệu? Hành động không hoàn tác.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<XemphimApiClient>().delete('/api/admin/movies/$id');
      if (!mounted) return;
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không xóa được: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (!auth.isAdmin) {
      return AdminScaffold(
        title: 'Quản trị',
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
                      'Chỉ tài khoản quản trị mới vào được khu vực này.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Phân quyền: đăng nhập bằng tài khoản admin (mặc định: admin@xemphim.local).',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9)),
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
      title: 'Tổng quan',
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
              child: _StatsStrip(
                nPhim: _nPhim,
                nDv: _nDv,
                nTl: _nTl,
                nTk: _nTk,
                nAdm: _nAdm,
                onRefresh: _loadAll,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 4, pad.right, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminCompactHeader(
                      title: 'Danh sách phim',
                      subtitle: 'Tìm theo tên, sửa hoặc xoá. Thay đổi hiển thị ngay trên ứng dụng xem phim.',
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final changed = await context.push<bool>(
                              AppRoutes.adminMovieNew,
                            );
                            if (!mounted) return;
                            if (changed == true) {
                              await _loadAll();
                            }
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Thêm phim'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.go(AppRoutes.adminActors),
                          icon: const Icon(Icons.people_outline, size: 18),
                          label: const Text('Diễn viên'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _loadAll,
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
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad.left, 16, pad.right, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                child: TextField(
                  controller: _q,
                  onSubmitted: (_) => _loadMovies(),
                  decoration: InputDecoration(
                    hintText: 'Tìm phim theo tên — Enter',
                    prefixIcon: const Icon(Icons.search, size: 22, color: AppTheme.onSurfaceVariant),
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search, color: AppTheme.primary),
                      onPressed: _loadMovies,
                      tooltip: 'Tìm',
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
            )
          else if (_err != null)
            SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Lỗi: $_err',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
            )
          else
            SliverLayoutBuilder(
              builder: (context, constraints) {
                final pad2 = AppLayout.pagePaddingForWidth(constraints.crossAxisExtent);
                final cc = _crossAxisCount(constraints.crossAxisExtent);
                if (_items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(pad2.left, 40, pad2.right, 40),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Text(
                            'Chưa có phim. Thêm bộ mới, hoặc chạy từ thư mục server: dart run bin/seed_sample_data.dart',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad2.left, 0, pad2.right, 32),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cc,
                      mainAxisSpacing: 24,
                      crossAxisSpacing: 20,
                      childAspectRatio: 0.58,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final raw = _items[i];
                        if (raw is! Map) return const SizedBox.shrink();
                        final m = Map<String, dynamic>.from(raw.map((k, v) => MapEntry(k.toString(), v)));
                        final name = m['name']?.toString() ?? '';
                        final slug = m['slug']?.toString() ?? '';
                        final id = (m['_id'] as num?)?.toInt() ?? 0;
                        final poster = m['poster_url']?.toString() ?? m['thumb_url']?.toString() ?? '';
                        final y = m['year'] ?? m['release_year'];
                        final year = y is int ? y : int.tryParse('$y') ?? 0;
                        final q = m['quality']?.toString() ?? '';
                        final t = m['type']?.toString() ?? 'single';
                        final n = name.isNotEmpty ? name : slug;
                        return AdminMovieAdminTile(
                          title: n,
                          posterUrl: poster,
                          year: year,
                          quality: q,
                          isSeries: t == 'series',
                          onEdit: slug.isEmpty
                              ? () {}
                              : () async {
                                  final changed = await context.push<bool>(
                                    AppRoutes.adminMovieEdit(slug),
                                  );
                                  if (!mounted) return;
                                  if (changed == true) {
                                    await _loadAll();
                                  }
                                },
                          onDelete: id > 0 ? () => _confirmDelete(id, n) : null,
                        );
                      },
                      childCount: _items.length,
                    ),
                  ),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.nPhim,
    required this.nDv,
    required this.nTl,
    required this.nTk,
    required this.nAdm,
    required this.onRefresh,
  });

  final int? nPhim;
  final int? nDv;
  final int? nTl;
  final int? nTk;
  final int? nAdm;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final narrow = w < 720;
    final cards = <Widget>[
      _StatCard(
        icon: Icons.movie_outlined,
        label: 'Phim',
        value: nPhim,
        color: const Color(0xFF1B6A7A),
      ),
      _StatCard(
        icon: Icons.people_outline,
        label: 'Diễn viên',
        value: nDv,
        color: const Color(0xFF5C4B8A),
      ),
      _StatCard(
        icon: Icons.category_outlined,
        label: 'Thể loại',
        value: nTl,
        color: const Color(0xFF2E6B3A),
      ),
      _StatCard(
        icon: Icons.verified_user_outlined,
        label: 'Tài khoản',
        value: nTk,
        sub: nAdm != null ? 'Trong đó quản trị: $nAdm' : null,
        color: const Color(0xFF8A4B2C),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Số liệu',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.onSurface.withValues(alpha: 0.8),
                  ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Cập nhật số liệu',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (narrow)
          ...cards.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: c,
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.sub,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int? value;
  final String? sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value == null ? '—' : '$value',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      sub!,
                      style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
