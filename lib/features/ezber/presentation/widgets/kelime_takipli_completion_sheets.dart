import 'package:flutter/material.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../../gamification/providers/gamification_providers.dart';

/// Dialog offering creation of a tracking badge after completing a Surah.
Future<bool?> showKelimeTakipliBadgePromptDialog(
  BuildContext context, {
  required String surahName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final cardBg = isDark ? const Color(0xFF1E2129) : Colors.white;
      final textColor = isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
      final subColor = isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

      return AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Text('🎉 ', style: TextStyle(fontSize: 22)),
            Expanded(
              child: Text(
                '$surahName Sûresi Tamamlandı',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: textColor),
              ),
            ),
          ],
        ),
        content: Text(
          'Mâşâallâh! Bu sure için rozet kartı oluşturup okumalarınızı takip etmek ister misiniz?',
          style: TextStyle(fontSize: 13.5, color: subColor, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Şimdilik Değil', style: TextStyle(color: subColor, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D9488),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Rozet Oluştur', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    },
  );
}

/// Bottom sheet summarizing Surah completion XP, read count, and unlocked badge.
Future<void> showKelimeTakipliCompletionSheet(
  BuildContext context, {
  required String surahName,
  required SurahCompletionResult result,
}) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SurahCompletionSheetContent(surahName: surahName, result: result),
  );
}

class _SurahCompletionSheetContent extends StatelessWidget {
  final String surahName;
  final SurahCompletionResult result;

  const _SurahCompletionSheetContent({
    required this.surahName,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2129) : Colors.white;
    final textColor = isDark ? const Color(0xFFE8DDD0) : const Color(0xFF1E2B27);
    final subColor = isDark ? const Color(0xFFA89888) : const Color(0xFF506861);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, -6))],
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
              decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            const Text('🌟', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text('Tebrikler! Mâşâallâh', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.5)),
            const SizedBox(height: 8),
            Text(
              '$surahName Sûresi kelime takipli dinleme & okuma kaydı başarıyla işlendi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: subColor, height: 1.4),
            ),
            const SizedBox(height: 20),
            _CompletionMetricsBanner(
              result: result,
              isDark: isDark,
              textColor: textColor,
              subColor: subColor,
            ),
            if (result.isBadgeUnlocked && result.unlockedBadgeName != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFD97706).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD97706), width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🏅', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text('Yeni Rozet: ${result.unlockedBadgeName}!', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFFD97706))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tamam', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletionMetricsBanner extends StatelessWidget {
  final SurahCompletionResult result;
  final bool isDark;
  final Color textColor;
  final Color subColor;

  const _CompletionMetricsBanner({
    required this.result,
    required this.isDark,
    required this.textColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262A34) : const Color(0xFFF4F6F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? const Color(0xFF383D4D) : const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _CompletionStatItem(emoji: '📖', value: '${result.readCount}/40 Okuma', label: 'Toplam Okuma', valueColor: const Color(0xFF0D9488), subColor: subColor),
          if (result.currentStreak > 1) ...[
            Container(width: 1, height: 36, color: Colors.grey.withValues(alpha: 0.3)),
            _CompletionStatItem(emoji: '🔥', value: '${result.currentStreak} Gün', label: 'Günlük Seri', valueColor: const Color(0xFFD97706), subColor: subColor),
          ],
          Container(width: 1, height: 36, color: Colors.grey.withValues(alpha: 0.3)),
          _CompletionStatItem(emoji: '✨', value: '+${result.xpGained} XP', label: 'Kazanılan Puan', valueColor: textColor, subColor: subColor),
        ],
      ),
    );
  }
}

class _CompletionStatItem extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color valueColor;
  final Color subColor;

  const _CompletionStatItem({
    required this.emoji,
    required this.value,
    required this.label,
    required this.valueColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: valueColor)),
        Text(label, style: TextStyle(fontSize: 11, color: subColor)),
      ],
    );
  }
}

/// Bottom sheet slider adjusting Arabic font size live.
void showKelimeTakipliFontSizeSheet(
  BuildContext context, {
  required double initialFontSize,
  required String fontFamily,
  required ValueChanged<double> onChanged,
}) {
  double fontSize = initialFontSize;
  showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return SafeArea(
            top: false,
            bottom: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Arapça Yazı Boyutu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Slider(
                    value: fontSize,
                    min: 18.0,
                    max: 42.0,
                    divisions: 12,
                    activeColor: const Color(0xFF0D9488),
                    label: fontSize.toInt().toString(),
                    onChanged: (val) {
                      setModalState(() => fontSize = val);
                      onChanged(val);
                    },
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: QuranStyleArabicText(
                      text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      fontSize: fontSize,
                      height: 1.9,
                      fontFamilyOverride: fontFamily,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
