import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/app_layout.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';

/// Phần đầu màn quản trị: cùng ngôn ngữ hình (kicker, tiêu đề lớn) với màn user editorial.
class AdminEditorialHeader extends StatelessWidget {
  const AdminEditorialHeader({
    super.key,
    required this.kicker,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String kicker;
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          kicker.toUpperCase(),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                letterSpacing: 4,
                color: AppTheme.primary,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                height: 1.1,
              ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.onSurface.withValues(alpha: 0.58),
                  fontWeight: FontWeight.w400,
                  height: 1.45,
                ),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: actions,
          ),
        ],
      ],
    );
  }
}

/// Thanh con: Phim / Diễn viên — cùng max width với nội dung.
class AdminSubnav extends StatelessWidget {
  const AdminSubnav({super.key});

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppLayout.pagePaddingForWidth(w);
    return Padding(
      padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.45)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _pill(
                    context,
                    label: 'Tổng quan',
                    selected: path == AppRoutes.admin,
                    onTap: () {
                      if (path != AppRoutes.admin) context.go(AppRoutes.admin);
                    },
                  ),
                  _pill(
                    context,
                    label: 'Diễn viên',
                    selected: path == AppRoutes.adminActors,
                    onTap: () {
                      if (path != AppRoutes.adminActors) context.go(AppRoutes.adminActors);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _pill(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppTheme.primary : AppTheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ),
      ),
    );
  }
}
