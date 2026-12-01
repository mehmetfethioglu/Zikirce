import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/share_card_data_helper.dart';

/// Tüm paylaşım kartlarında (Zikir, İstatistik Karnesi, İstikrar Serisi ve Paylaşım Stüdyosu)
/// ortak kullanılan "🎲 Rastgele Değiştir" ve "📖 Ayet / Hadis Seç" kontrol çubuğu.
class ShareQuoteControlBar extends StatelessWidget {
  final SpiritualQuote activeQuote;
  final VoidCallback onRandomize;
  final VoidCallback onOpenPicker;
  final bool isDark;
  final bool compact;

  const ShareQuoteControlBar({
    super.key,
    required this.activeQuote,
    required this.onRandomize,
    required this.onOpenPicker,
    required this.isDark,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isAyet = activeQuote.type == SpiritualQuoteType.ayet;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A232E) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.gold500.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _QuoteSourcePreview(
              activeQuote: activeQuote,
              badgeLabel: isAyet ? 'Âyet' : 'Hadis',
              badgeIcon: isAyet ? '📖' : '📜',
              isDark: isDark,
              compact: compact,
              onTap: onOpenPicker,
            ),
          ),
          const SizedBox(width: 8),
          _RandomizeQuoteChip(isDark: isDark, onTap: onRandomize),
          const SizedBox(width: 6),
          _OpenPickerChip(onTap: onOpenPicker),
        ],
      ),
    );
  }
}

class _QuoteSourcePreview extends StatelessWidget {
  final SpiritualQuote activeQuote;
  final String badgeLabel;
  final String badgeIcon;
  final bool isDark;
  final bool compact;
  final VoidCallback onTap;

  const _QuoteSourcePreview({
    required this.activeQuote,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.isDark,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Text(badgeIcon, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$badgeLabel • ${activeQuote.source}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                if (!compact)
                  Text(
                    activeQuote.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RandomizeQuoteChip extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _RandomizeQuoteChip({
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.gold500.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.gold500.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shuffle_rounded,
              size: 14,
              color: AppColors.gold500,
            ),
            const SizedBox(width: 4),
            Text(
              'Rastgele',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.gold400 : const Color(0xFF92400E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenPickerChip extends StatelessWidget {
  final VoidCallback onTap;

  const _OpenPickerChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.gold500,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 14, color: Colors.black),
            SizedBox(width: 4),
            Text(
              'Seç',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
