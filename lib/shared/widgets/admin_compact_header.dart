import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Tiêu đề màn quản trị — canh trái, gọn, không trùng phong cách footer trang user.
class AdminCompactHeader extends StatelessWidget {
  const AdminCompactHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppTheme.onSurface,
              ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.92),
            ),
          ),
        ],
      ],
    );
  }
}
