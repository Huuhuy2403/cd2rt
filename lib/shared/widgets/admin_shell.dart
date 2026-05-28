import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/layout/app_layout.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';

/// Khung chung trang quản trị: AppBar, nút về ứng dụng, menu trái (rail màn hình lớn / drawer hẹp).
class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final Widget body;

  int _indexForPath(String p) {
    if (p == AppRoutes.admin || p == '/admin/') return 0;
    if (p.startsWith(AppRoutes.adminActors)) return 1;
    if (p.startsWith('/admin/movie')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final selected = _indexForPath(path);
    final isMovieForm = path.contains('/admin/movie');
    void goIndex(int i) {
      if (i == 0) {
        context.go(AppRoutes.admin);
      } else if (i == 1) {
        context.go(AppRoutes.adminActors);
      } else {
        context.push(AppRoutes.adminMovieNew);
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        if (wide) {
          return Scaffold(
            backgroundColor: const Color(0xFFF3F1EF),
            appBar: _appBar(context, hasRail: true, isMovieForm: isMovieForm),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NavigationRail(
                  backgroundColor: Colors.white,
                  selectedIndex: selected.clamp(0, 2),
                  onDestinationSelected: goIndex,
                  labelType: NavigationRailLabelType.all,
                  selectedIconTheme: const IconThemeData(color: AppTheme.primary),
                  selectedLabelTextStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppTheme.primary,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppTheme.onSurface.withValues(alpha: 0.55),
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: IconButton(
                      tooltip: 'Về trang xem phim',
                      icon: const Icon(Icons.play_circle_filled_outlined, color: AppTheme.primary, size: 28),
                      onPressed: () => context.go(AppRoutes.home),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard),
                      label: Text('Tổng quan'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.people_outline),
                      selectedIcon: Icon(Icons.people),
                      label: Text('Diễn viên'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.add_box_outlined),
                      selectedIcon: Icon(Icons.add_box),
                      label: Text('Thêm phim'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFE5E1DD)),
                Expanded(
                  child: ColoredBox(
                    color: const Color(0xFFF3F1EF),
                    child: _bodyConstrained(context, body),
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: const Color(0xFFF3F1EF),
          appBar: _appBar(context, showMenu: !isMovieForm, isMovieForm: isMovieForm),
          drawer: isMovieForm ? null : _navDrawer(context, path, goIndex, selected),
          body: _bodyConstrained(context, body),
        );
      },
    );
  }

  Widget _bodyConstrained(BuildContext context, Widget child) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth + 80),
        child: child,
      ),
    );
  }

  PreferredSizeWidget _appBar(
    BuildContext context, {
    bool showMenu = false,
    bool hasRail = false,
    bool isMovieForm = false,
  }) {
    final leading = () {
      if (isMovieForm) {
        return IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.admin);
            }
          },
        );
      }
      if (hasRail) {
        return null;
      }
      if (showMenu) {
        return Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        );
      }
      return IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.admin);
          }
        },
      );
    }();

    return AppBar(
      title: Text(title),
      backgroundColor: AppTheme.surface,
      foregroundColor: AppTheme.onSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: leading,
      actions: [
        Consumer<AuthController>(
          builder: (c, a, _) {
            final e = a.user?.email ?? '';
            if (e.isEmpty) return const SizedBox.shrink();
            return Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  e,
                  style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9)),
                ),
              ),
            );
          },
        ),
        TextButton.icon(
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.movie_outlined, size: 20),
          label: const Text('Về trang xem phim'),
        ),
      ],
    );
  }

  Widget _navDrawer(
    BuildContext context,
    String path,
    void Function(int) goIndex,
    int selected,
  ) {
    return Drawer(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const DrawerHeader(
            child: Text(
              'Quản trị nội dung',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.space_dashboard_outlined),
            title: const Text('Tổng quan'),
            selected: selected == 0,
            onTap: () {
              Navigator.pop(context);
              goIndex(0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Diễn viên'),
            selected: selected == 1,
            onTap: () {
              Navigator.pop(context);
              goIndex(1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.add_box_outlined),
            title: const Text('Thêm phim mới'),
            selected: selected == 2,
            onTap: () {
              Navigator.pop(context);
              goIndex(2);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Về ứng dụng xem phim'),
            onTap: () {
              Navigator.pop(context);
              context.go(AppRoutes.home);
            },
          ),
        ],
      ),
    );
  }

}
