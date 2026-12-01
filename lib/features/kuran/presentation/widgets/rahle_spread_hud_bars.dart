import 'package:flutter/material.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/widgets/tv_focusable.dart';

/// Top HUD overlay bar displaying book title, spread info, and quick TV actions.
class RahleTopHudBar extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final String bookTitle;
  final String spreadSubtitle;
  final Color accentColor;
  final bool isBookmarked;
  final VoidCallback? onExit;
  final VoidCallback? onExitSpreadMode;
  final VoidCallback? onOpenTableOfContents;
  final VoidCallback? onToggleBookmark;
  final VoidCallback? onOpenSettings;

  const RahleTopHudBar({
    super.key,
    required this.layout,
    required this.bookTitle,
    required this.spreadSubtitle,
    required this.accentColor,
    required this.isBookmarked,
    this.onExit,
    this.onExitSpreadMode,
    this.onOpenTableOfContents,
    this.onToggleBookmark,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final compactHud = layout.windowSize.width < 820.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compactHud ? 10 : 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF140E0A).withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Row(
        children: [
          if (onExit != null) ...[
            _RahleHudActionButton(
              onPressed: onExit,
              icon: Icons.arrow_back_rounded,
              iconColor: accentColor,
              label: 'Kitaplığa Dön',
              compact: compactHud,
            ),
            SizedBox(width: compactHud ? 6 : 12),
          ],
          Icon(Icons.menu_book_rounded, size: 20, color: accentColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  bookTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFFDF8EE)),
                ),
                Text(
                  spreadSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: accentColor),
                ),
              ],
            ),
          ),
          if (onExitSpreadMode != null) ...[
            _RahleHudActionButton(
              onPressed: onExitSpreadMode,
              icon: Icons.chrome_reader_mode_rounded,
              iconColor: accentColor,
              label: 'Tek Sayfa',
              compact: compactHud,
            ),
            const SizedBox(width: 6),
          ],
          if (onOpenTableOfContents != null) ...[
            _RahleHudActionButton(
              onPressed: onOpenTableOfContents,
              icon: Icons.format_list_bulleted_rounded,
              iconColor: accentColor,
              label: 'İçindekiler (▲)',
              compact: compactHud,
            ),
            const SizedBox(width: 6),
          ],
          if (onToggleBookmark != null) ...[
            _RahleHudActionButton(
              onPressed: onToggleBookmark,
              icon: isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              iconColor: isBookmarked ? const Color(0xFFE53935) : accentColor,
              label: isBookmarked ? 'Ayraçlı' : 'Ayraç Ekle',
              compact: compactHud,
            ),
            const SizedBox(width: 6),
          ],
          if (onOpenSettings != null)
            _RahleHudActionButton(
              onPressed: onOpenSettings,
              icon: Icons.tune_rounded,
              iconColor: accentColor,
              label: 'Görünüm (▼)',
              compact: compactHud,
            ),
        ],
      ),
    );
  }
}

class _RahleHudActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool compact;

  const _RahleHudActionButton({
    required this.onPressed,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      onPressed: onPressed,
      borderRadius: 12,
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          if (!compact) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFDF8EE)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom HUD bar with prev/next spread navigation buttons and TV D-pad hints.
class RahleBottomHudBar extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final Color accentColor;
  final bool isRtl;
  final VoidCallback onTriggerPrevious;
  final VoidCallback onTriggerNext;

  const RahleBottomHudBar({
    super.key,
    required this.layout,
    required this.accentColor,
    required this.isRtl,
    required this.onTriggerPrevious,
    required this.onTriggerNext,
  });

  @override
  Widget build(BuildContext context) {
    final leftLabel = isRtl ? '▶ Sonraki Çift Sayfa' : '◀ Önceki Çift Sayfa';
    final rightLabel = isRtl ? '◀ Önceki Çift Sayfa' : '▶ Sonraki Çift Sayfa';
    final leftAction = isRtl ? onTriggerNext : onTriggerPrevious;
    final rightAction = isRtl ? onTriggerPrevious : onTriggerNext;
    final showKeyHints = layout.windowSize.width >= 760.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF140E0A).withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.40), width: 1.1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: TvFocusable(
              onPressed: leftAction,
              borderRadius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Text(
                '[$leftLabel]',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accentColor),
              ),
            ),
          ),
          if (showKeyHints)
            const Flexible(
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  _RemoteKeyHintBadge(label: '[OK Araç Çubuğu]'),
                  _RemoteKeyHintBadge(label: '[▲ İçindekiler]'),
                  _RemoteKeyHintBadge(label: '[▼ Yazı & Tema]'),
                  _RemoteKeyHintBadge(label: '[0-9 Sayfaya Atla]'),
                ],
              ),
            ),
          Flexible(
            child: TvFocusable(
              onPressed: rightAction,
              borderRadius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Text(
                '[$rightLabel]',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accentColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteKeyHintBadge extends StatelessWidget {
  final String label;

  const _RemoteKeyHintBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFEAE0D0)),
      ),
    );
  }
}
