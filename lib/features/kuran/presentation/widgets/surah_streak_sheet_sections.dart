import 'package:flutter/material.dart';
import '../../../gamification/models/badge_models.dart';
import 'add_custom_quran_badge_sheet.dart';

/// Header row with icon badge, edit action, progress tag, and vird title.
class SurahStreakHeader extends StatelessWidget {
  final String title;
  final String icon;
  final String badgeText;
  final List<Color> bgGradient;
  final bool isInfinite;
  final int progressPct;
  final CustomQuranBadge? customBadge;
  final VoidCallback? onBadgeUpdated;
  final Color accentColor;
  final Color primaryTextColor;

  const SurahStreakHeader({
    super.key,
    required this.title,
    required this.icon,
    required this.badgeText,
    required this.bgGradient,
    required this.isInfinite,
    required this.progressPct,
    required this.customBadge,
    required this.onBadgeUpdated,
    required this.accentColor,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: bgGradient),
                boxShadow: [BoxShadow(color: accentColor.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))],
              ),
              alignment: Alignment.center,
              child: Text(icon, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                        child: Text(badgeText, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: accentColor)),
                      ),
                      const Spacer(),
                      if (customBadge != null)
                        _EditCustomBadgeButton(
                          customBadge: customBadge!,
                          onBadgeUpdated: onBadgeUpdated,
                          accentColor: accentColor,
                        ),
                      Text(isInfinite ? '∞ Sonsuz' : '%$progressPct', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: accentColor)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('$title Virdi', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: primaryTextColor)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditCustomBadgeButton extends StatelessWidget {
  final CustomQuranBadge customBadge;
  final VoidCallback? onBadgeUpdated;
  final Color accentColor;

  const _EditCustomBadgeButton({required this.customBadge, required this.onBadgeUpdated, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        AddCustomQuranBadgeSheet.show(context, badgeToEdit: customBadge, onBadgeCreated: onBadgeUpdated);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accentColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_outlined, size: 12, color: accentColor),
            const SizedBox(width: 3),
            Text('Hedefi Düzenle', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: accentColor)),
          ],
        ),
      ),
    );
  }
}

/// Three-column reading count, daily streak, and remaining summary card.
class SurahStreakSummaryCard extends StatelessWidget {
  final bool isInfinite;
  final int displayCount;
  final int targetDays;
  final int streakDays;
  final int dailyTarget;
  final int todayReadCount;
  final int remainingDays;
  final Color accentColor;
  final Color surfaceBg;
  final Color borderStroke;
  final Color secondaryTextColor;

  const SurahStreakSummaryCard({
    super.key,
    required this.isInfinite,
    required this.displayCount,
    required this.targetDays,
    required this.streakDays,
    required this.dailyTarget,
    required this.todayReadCount,
    required this.remainingDays,
    required this.accentColor,
    required this.surfaceBg,
    required this.borderStroke,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderStroke)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StreakStatColumn(label: 'Toplam Okuma', value: isInfinite ? '$displayCount' : '$displayCount/$targetDays', valueColor: accentColor),
          Container(width: 1, height: 28, color: borderStroke),
          _StreakStatColumn(label: 'Günlük Seri', value: streakDays > 0 ? '🔥 $streakDays Gün' : '0 Gün', valueColor: const Color(0xFFEF6C00)),
          Container(width: 1, height: 28, color: borderStroke),
          if (isInfinite || dailyTarget > 1)
            _StreakStatColumn(label: 'Bugünkü Hedef', value: dailyTarget > 1 ? '$todayReadCount/$dailyTarget' : 'Serbest', valueColor: const Color(0xFF2E7D32))
          else
            _StreakStatColumn(label: 'Kalan', value: '$remainingDays', valueColor: secondaryTextColor),
        ],
      ),
    );
  }
}

class _StreakStatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StreakStatColumn({required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: valueColor)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}

/// Daily reading target progress banner.
class SurahStreakDailyTargetBanner extends StatelessWidget {
  final int dailyTarget;
  final int todayReadCount;
  final Color accentColor;

  const SurahStreakDailyTargetBanner({super.key, required this.dailyTarget, required this.todayReadCount, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    final isDone = todayReadCount >= dailyTarget;
    final statusColor = isDone ? const Color(0xFF2E7D32) : accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Text('🎯', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Bugünkü Hedef ($dailyTarget Okuma)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accentColor)),
                    Text(isDone ? '✓ Tamamlandı' : '$todayReadCount/$dailyTarget Okundu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (todayReadCount / dailyTarget.toDouble()).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: accentColor.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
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

/// Spiritual virtue description box inside SurahStreakDetailBottomSheet.
class SurahStreakVirtueCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color primaryTextColor;

  const SurahStreakVirtueCard({super.key, required this.title, required this.subtitle, required this.accentColor, required this.primaryTextColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🌿', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$title Manevi Bereketi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: accentColor)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 11.5, height: 1.4, color: primaryTextColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
