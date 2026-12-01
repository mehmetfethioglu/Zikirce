import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';

class BulkKazaStepOneContent extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final int olderDatesCount;
  final bool isSubmitting;
  final VoidCallback onRejectOlderDays;
  final VoidCallback onProceedToStepTwo;

  const BulkKazaStepOneContent({
    super.key,
    required this.colors,
    required this.isDark,
    required this.olderDatesCount,
    required this.isSubmitting,
    required this.onRejectOlderDays,
    required this.onProceedToStepTwo,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.accent.withValues(alpha: isDark ? 0.25 : 0.14),
            border: Border.all(
              color: colors.accent.withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: const Text('⏳', style: TextStyle(fontSize: 26)),
        ),
        const SizedBox(height: 16),
        Text(
          'Eski Günler Tespit Edildi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
            letterSpacing: -0.3,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          '3 günden daha eski ($olderDatesCount gün) eksik kayıtlarınız bulunmaktadır.\n\nBu günler için kaza borcu eklemek ister misiniz?',
          style: TextStyle(
            fontSize: 13.5,
            color: colors.secondaryText,
            height: 1.45,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSubmitting ? null : onRejectOlderDays,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.secondaryText,
                  side: BorderSide(
                    color: colors.borderStroke.withValues(alpha: 0.6),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text(
                  'Hayır, Ekleme',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: isSubmitting ? null : onProceedToStepTwo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.accentText,
                  elevation: 3,
                  shadowColor: colors.accent.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text(
                  'Evet, Kaza Ekle',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class BulkKazaStepTwoContent extends StatelessWidget {
  final AppThemeColors colors;
  final List<String> kazaPrayerTypes;
  final Map<String, (String icon, String color)> kazaPrayerMeta;
  final Map<String, int> kazaCounts;
  final bool isSubmitting;
  final VoidCallback onBack;
  final void Function(String prayer, int delta) onAdjustCount;
  final VoidCallback onSubmit;

  const BulkKazaStepTwoContent({
    super.key,
    required this.colors,
    required this.kazaPrayerTypes,
    required this.kazaPrayerMeta,
    required this.kazaCounts,
    required this.isSubmitting,
    required this.onBack,
    required this.onAdjustCount,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Toplu Kaza Ekle',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Her vakit için eklemek istediğiniz miktarı ayarlayabilirsiniz:',
          style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: kazaPrayerTypes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final prayer = kazaPrayerTypes[index];
              final count = kazaCounts[prayer] ?? 0;
              final meta = kazaPrayerMeta[prayer] ?? ('🕌', '#D4A574');
              return _BulkKazaCounterRow(
                prayer: prayer,
                iconEmoji: meta.$1,
                count: count,
                colors: colors,
                onAdjust: (delta) => onAdjustCount(prayer, delta),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: isSubmitting ? null : onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            elevation: 3,
            shadowColor: const Color(0xFF2E7D32).withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          child: isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Kaza Borcuna Ekle ve Tamamla',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}

class _BulkKazaCounterRow extends StatelessWidget {
  final String prayer;
  final String iconEmoji;
  final int count;
  final AppThemeColors colors;
  final ValueChanged<int> onAdjust;

  const _BulkKazaCounterRow({
    required this.prayer,
    required this.iconEmoji,
    required this.count,
    required this.colors,
    required this.onAdjust,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.borderStroke.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Text(iconEmoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              prayer,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
          BulkKazaStepperButton(
            icon: Icons.remove_rounded,
            onTap: count > 0 ? () => onAdjust(-1) : null,
            colors: colors,
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 36),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            alignment: Alignment.center,
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: count > 0 ? colors.accent : colors.secondaryTextAlt,
              ),
            ),
          ),
          BulkKazaStepperButton(
            icon: Icons.add_rounded,
            onTap: () => onAdjust(1),
            colors: colors,
          ),
        ],
      ),
    );
  }
}

class BulkKazaStepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final AppThemeColors colors;

  const BulkKazaStepperButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: colors.streakBg.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: colors.borderStroke.withValues(alpha: 0.4),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 16,
            color: onTap != null
                ? colors.primaryText
                : colors.secondaryTextAlt.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
