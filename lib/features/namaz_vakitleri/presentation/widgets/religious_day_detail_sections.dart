import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Dini gün detay alt sayfasındaki başlık, fazilet, dua ve önerilen ibadet kartları.
class ReligiousDayDetailHeader extends StatelessWidget {
  final String emoji;
  final String title;
  final String dateLabel;
  final AppThemeColors colors;

  const ReligiousDayDetailHeader({
    super.key,
    required this.emoji,
    required this.title,
    required this.dateLabel,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 24)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                dateLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ReligiousDayInfoSectionCard extends StatelessWidget {
  final String title;
  final String body;
  final AppThemeColors colors;

  const ReligiousDayInfoSectionCard({
    super.key,
    required this.title,
    required this.body,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: colors.secondaryTextAlt,
            ),
          ),
        ],
      ),
    );
  }
}

class ReligiousDayDuaCard extends StatelessWidget {
  final String arabicDua;
  final String transliteration;
  final String meaning;
  final AppThemeColors colors;

  const ReligiousDayDuaCard({
    super.key,
    required this.arabicDua,
    required this.transliteration,
    required this.meaning,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranStyleArabicText(
            text: arabicDua,
            fontSize: 22,
            height: 2.0,
            color: colors.primaryText,
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 8),
          Text(
            transliteration,
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            meaning,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: colors.secondaryTextAlt,
            ),
          ),
        ],
      ),
    );
  }
}

class ReligiousDayActsCard extends StatelessWidget {
  final bool isTr;
  final List<String> acts;
  final String recommendedZikir;
  final AppThemeColors colors;

  const ReligiousDayActsCard({
    super.key,
    required this.isTr,
    required this.acts,
    required this.recommendedZikir,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTr ? 'Önerilen İbadetler' : 'Recommended Worship',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          for (final act in acts)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 15, color: colors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      act,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (recommendedZikir.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${isTr ? "Önerilen Zikir" : "Suggested Dhikr"}: $recommendedZikir',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReligiousDayActionPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const ReligiousDayActionPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.filled,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: filled ? colors.accent : colors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: filled ? colors.accent : colors.borderStroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: filled ? Colors.white : colors.primaryText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: filled ? Colors.white : colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
