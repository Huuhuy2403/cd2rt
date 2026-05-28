import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_cached_image.dart';

/// Thẻ phim trong lưới quản trị (poster + tên) — cùng “khối hình” với thẻ Khám phá.
class AdminMovieAdminTile extends StatefulWidget {
  const AdminMovieAdminTile({
    super.key,
    required this.title,
    required this.posterUrl,
    required this.year,
    required this.quality,
    required this.isSeries,
    required this.onEdit,
    this.onDelete,
  });

  final String title;
  final String posterUrl;
  final int year;
  final String quality;
  final bool isSeries;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  State<AdminMovieAdminTile> createState() => _AdminMovieAdminTileState();
}

class _AdminMovieAdminTileState extends State<AdminMovieAdminTile> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final q = (widget.quality).trim();
    final qual = q.isEmpty ? '—' : (q.length <= 10 ? q.toUpperCase() : q.substring(0, 10).toUpperCase());
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onEdit,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.06),
                        blurRadius: 32,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (widget.posterUrl.isNotEmpty)
                          AppCachedImage(
                            imageUrl: widget.posterUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 320,
                            error: ColoredBox(
                              color: AppTheme.surfaceContainer,
                              child: Icon(Icons.movie_outlined, size: 40, color: Colors.grey.shade400),
                            ),
                          )
                        else
                          ColoredBox(color: AppTheme.surfaceContainer),
                        Positioned.fill(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: _hover ? 1 : 0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    AppTheme.onSurface.withValues(alpha: 0.35),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.onDelete != null)
                                Material(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(8),
                                  child: IconButton(
                                    tooltip: 'Xóa',
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    color: Colors.red.shade700,
                                    onPressed: widget.onDelete,
                                  ),
                                ),
                              if (widget.onDelete != null) const SizedBox(width: 4),
                              Material(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(8),
                                child: IconButton(
                                  tooltip: 'Sửa',
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  color: AppTheme.primary,
                                  onPressed: widget.onEdit,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 8,
                          bottom: 8,
                          right: 8,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.onSurface.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  qual,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                widget.isSeries ? 'BỘ' : 'LẺ',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.2),
              ),
              const SizedBox(height: 4),
              Text(
                widget.year > 0 ? '${widget.year}' : '—',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
