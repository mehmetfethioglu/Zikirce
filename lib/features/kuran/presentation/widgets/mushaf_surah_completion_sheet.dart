import 'package:flutter/material.dart';
import '../../../gamification/providers/gamification_providers.dart';

Future<void> showMushafSurahCompletionSheet({
  required BuildContext context,
  required String surahName,
  required SurahCompletionResult result,
  required Future<void> Function() onCompleteAndExit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MushafSurahCompletionSheet(
      surahName: surahName,
      result: result,
      onCompleteAndExit: () async {
        Navigator.of(ctx).pop();
        await onCompleteAndExit();
      },
      onContinueReading: () => Navigator.of(ctx).pop(),
    ),
  );
}

class _MushafSurahCompletionSheet extends StatelessWidget {
  final String surahName;
  final SurahCompletionResult result;
  final VoidCallback onCompleteAndExit;
  final VoidCallback onContinueReading;

  const _MushafSurahCompletionSheet({
    required this.surahName,
    required this.result,
    required this.onCompleteAndExit,
    required this.onContinueReading,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2129) : Colors.white;
    final textColor =
        isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final subColor =
        isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('🌟', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'Tebrikler! Mâşâallâh',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$surahName Sûresi tilavetiniz başarıyla kaydedildi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: subColor),
            ),
            const SizedBox(height: 20),
            _SurahRewardsSummaryCard(result: result, subColor: subColor),
            if (result.isBadgeUnlocked && result.unlockedBadgeName != null) ...[
              const SizedBox(height: 16),
              _SurahBadgeUnlockedBanner(
                badgeName: result.unlockedBadgeName!,
                textColor: textColor,
              ),
            ],
            const SizedBox(height: 24),
            _SurahCompletionActionRow(
              onCompleteAndExit: onCompleteAndExit,
              onContinueReading: onContinueReading,
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahRewardsSummaryCard extends StatelessWidget {
  final SurahCompletionResult result;
  final Color subColor;

  const _SurahRewardsSummaryCard({
    required this.result,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2D7D76).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF2D7D76).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SurahRewardMetricItem(
            emoji: '⚡',
            valueText: '+${result.xpGained} XP',
            labelText: 'Kazanıldı',
            valueColor: const Color(0xFF2D7D76),
            subColor: subColor,
          ),
          if (result.readCount > 0) ...[
            Container(
              width: 1,
              height: 36,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            _SurahRewardMetricItem(
              emoji: '📖',
              valueText: '${result.readCount}/40 Okuma',
              labelText: 'Toplam Okuma',
              valueColor: const Color(0xFF2D7D76),
              subColor: subColor,
            ),
          ],
          if (result.currentStreak > 1) ...[
            Container(
              width: 1,
              height: 36,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            _SurahRewardMetricItem(
              emoji: '🔥',
              valueText: '${result.currentStreak} Gün',
              labelText: 'Günlük Seri',
              valueColor: const Color(0xFFD97706),
              subColor: subColor,
            ),
          ],
        ],
      ),
    );
  }
}

class _SurahRewardMetricItem extends StatelessWidget {
  final String emoji;
  final String valueText;
  final String labelText;
  final Color valueColor;
  final Color subColor;

  const _SurahRewardMetricItem({
    required this.emoji,
    required this.valueText,
    required this.labelText,
    required this.valueColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(
          valueText,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        Text(labelText, style: TextStyle(fontSize: 11, color: subColor)),
      ],
    );
  }
}

class _SurahBadgeUnlockedBanner extends StatelessWidget {
  final String badgeName;
  final Color textColor;

  const _SurahBadgeUnlockedBanner({
    required this.badgeName,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFD97706).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD97706).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Text('🏆 ', style: TextStyle(fontSize: 22)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Yeni Rozet Açıldı!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD97706),
                  ),
                ),
                Text(
                  badgeName,
                  style: TextStyle(fontSize: 12, color: textColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SurahCompletionActionRow extends StatelessWidget {
  final VoidCallback onCompleteAndExit;
  final VoidCallback onContinueReading;

  const _SurahCompletionActionRow({
    required this.onCompleteAndExit,
    required this.onContinueReading,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onCompleteAndExit,
            child: const Text(
              'Tamamla & Çık',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D7D76),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onContinueReading,
            child: const Text(
              'Okumaya Devam',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
