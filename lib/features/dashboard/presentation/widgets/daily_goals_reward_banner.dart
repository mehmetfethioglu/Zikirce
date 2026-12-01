import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Altın Gün tamamlandığında Sürpriz Sandık ve paylaşım aksiyonlarını gösteren kutu.
class DailyGoalsChestBanner extends StatelessWidget {
  final bool isDark;
  final bool isClaimed;
  final VoidCallback onOpenChest;
  final VoidCallback onShareGoldenDay;

  const DailyGoalsChestBanner({
    super.key,
    required this.isDark,
    required this.isClaimed,
    required this.onOpenChest,
    required this.onShareGoldenDay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF2A2510), Color(0xFF1E1B0E)]
              : const [Color(0xFFFEF08A), Color(0xFFFDE047)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAB308), width: 1.5),
      ),
      child: Column(
        children: [
          _ChestHeaderRow(
            isDark: isDark,
            isClaimed: isClaimed,
            onOpenChest: onOpenChest,
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onShareGoldenDay,
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark
                    ? const Color(0xFFFACC15)
                    : const Color(0xFF854D0E),
                side: const BorderSide(color: Color(0xFFEAB308)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.share_rounded, size: 16),
              label: Text(
                l10n.isTurkish
                    ? 'Altın Gün Kartını Paylaş'
                    : 'Share Golden Day Card',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChestHeaderRow extends StatelessWidget {
  final bool isDark;
  final bool isClaimed;
  final VoidCallback onOpenChest;

  const _ChestHeaderRow({
    required this.isDark,
    required this.isClaimed,
    required this.onOpenChest,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        const Text('🎁', style: TextStyle(fontSize: 28)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.isTurkish
                    ? 'Tebrikler! Altın Gün Tamamlandı 🎉'
                    : 'Congratulations! Golden Day Complete 🎉',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFFFACC15)
                      : const Color(0xFF854D0E),
                ),
              ),
              Text(
                isClaimed
                    ? (l10n.isTurkish
                        ? 'Bugünkü sandık açıldı.'
                        : 'Today\'s chest claimed.')
                    : (l10n.isTurkish
                        ? 'Sürpriz sandığınız hazır!'
                        : 'Your surprise chest is ready!'),
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white70 : const Color(0xFFA16207),
                ),
              ),
            ],
          ),
        ),
        ElevatedButton(
          onPressed: isClaimed ? null : onOpenChest,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEAB308),
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            isClaimed
                ? (l10n.isTurkish ? 'Açıldı ✅' : 'Claimed ✅')
                : (l10n.isTurkish ? 'Aç 🎁' : 'Open 🎁'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

/// Hedefler henüz tamamlanmadığında gösterilen paylaşım ipucu kutusu.
class DailyGoalsHintBanner extends StatelessWidget {
  const DailyGoalsHintBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        children: [
          const Text('💡', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.isTurkish
                  ? 'Her hedefin yanındaki paylaş butonundan o hedefe özel ayet/hadis kartını paylaşabilirsiniz.'
                  : 'Tap the share button next to any goal to share its dedicated verse/hadith card.',
              style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
            ),
          ),
        ],
      ),
    );
  }
}
