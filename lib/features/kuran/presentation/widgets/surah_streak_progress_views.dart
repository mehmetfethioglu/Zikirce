import 'package:flutter/material.dart';

/// Progress grid, milestone bar, or infinite spiritual rank visualization.
class SurahStreakProgressSection extends StatelessWidget {
  final bool isInfinite;
  final int targetDays;
  final int displayCount;
  final int progressPct;
  final Color accentColor;
  final Color cardBg;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const SurahStreakProgressSection({
    super.key,
    required this.isInfinite,
    required this.targetDays,
    required this.displayCount,
    required this.progressPct,
    required this.accentColor,
    required this.cardBg,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final titleText = isInfinite
        ? 'Sonsuz Vird & Manevi Eşikler'
        : (targetDays <= 100
            ? '$targetDays Okuma İlerleme Tablosu'
            : '$targetDays Okuma Kilometre Taşları');
    final trailingText = isInfinite
        ? '$displayCount Okuma Yapıldı'
        : (displayCount >= targetDays
            ? '🎉 Hedef Tamamlandı!'
            : '$displayCount/$targetDays Okuma');

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(titleText, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryTextColor)),
            Text(trailingText, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accentColor)),
          ],
        ),
        const SizedBox(height: 10),
        if (!isInfinite && targetDays <= 100)
          _StreakGridCard(
            targetDays: targetDays,
            displayCount: displayCount,
            accentColor: accentColor,
            cardBg: cardBg,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            secondaryTextColor: secondaryTextColor,
          )
        else if (!isInfinite && targetDays > 100)
          _StreakMilestoneBarCard(
            targetDays: targetDays,
            displayCount: displayCount,
            progressPct: progressPct,
            accentColor: accentColor,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
          )
        else
          _InfiniteMilestoneSection(
            displayCount: displayCount,
            accentColor: accentColor,
            surfaceBg: surfaceBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
          ),
      ],
    );
  }
}

class _StreakGridCard extends StatelessWidget {
  final int targetDays;
  final int displayCount;
  final Color accentColor;
  final Color cardBg;
  final Color surfaceBg;
  final Color borderStroke;
  final Color secondaryTextColor;

  const _StreakGridCard({
    required this.targetDays,
    required this.displayCount,
    required this.accentColor,
    required this.cardBg,
    required this.surfaceBg,
    required this.borderStroke,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderStroke),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: targetDays <= 21 ? 7 : (targetDays <= 40 ? 8 : 10),
          crossAxisSpacing: 5,
          mainAxisSpacing: 5,
          childAspectRatio: targetDays <= 40 ? 1.1 : 1.0,
        ),
        itemCount: targetDays,
        itemBuilder: (context, index) {
          final day = index + 1;
          final isDone = day <= displayCount;
          final isCurrent = day == displayCount + 1;
          final bg = isDone ? accentColor : (isCurrent ? accentColor.withValues(alpha: 0.18) : cardBg);
          final border = (isDone || isCurrent) ? accentColor : borderStroke;
          final textCol = isDone ? Colors.white : (isCurrent ? accentColor : secondaryTextColor.withValues(alpha: 0.6));

          return Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border, width: isCurrent ? 1.5 : 1),
            ),
            alignment: Alignment.center,
            child: Text(
              isDone ? '✓' : '$day',
              style: TextStyle(
                fontSize: targetDays <= 40 ? 9.5 : 8.5,
                fontWeight: isDone || isCurrent ? FontWeight.bold : FontWeight.normal,
                color: textCol,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StreakMilestoneBarCard extends StatelessWidget {
  final int targetDays;
  final int displayCount;
  final int progressPct;
  final Color accentColor;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;

  const _StreakMilestoneBarCard({
    required this.targetDays,
    required this.displayCount,
    required this.progressPct,
    required this.accentColor,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Toplam İlerleme', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryTextColor)),
              Text('%$progressPct ($displayCount/$targetDays)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: accentColor)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (displayCount / targetDays.toDouble()).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: borderStroke,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MilestonePill(label: 'Başla', targetValue: 0, currentValue: displayCount, accentColor: accentColor, borderStroke: borderStroke),
              _MilestonePill(label: '%25', targetValue: (targetDays * 0.25).round(), currentValue: displayCount, accentColor: accentColor, borderStroke: borderStroke),
              _MilestonePill(label: '%50', targetValue: (targetDays * 0.50).round(), currentValue: displayCount, accentColor: accentColor, borderStroke: borderStroke),
              _MilestonePill(label: '%75', targetValue: (targetDays * 0.75).round(), currentValue: displayCount, accentColor: accentColor, borderStroke: borderStroke),
              _MilestonePill(label: 'Hedef', targetValue: targetDays, currentValue: displayCount, accentColor: accentColor, borderStroke: borderStroke),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilestonePill extends StatelessWidget {
  final String label;
  final int targetValue;
  final int currentValue;
  final Color accentColor;
  final Color borderStroke;

  const _MilestonePill({
    required this.label,
    required this.targetValue,
    required this.currentValue,
    required this.accentColor,
    required this.borderStroke,
  });

  @override
  Widget build(BuildContext context) {
    final reached = currentValue >= targetValue;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
          decoration: BoxDecoration(
            color: reached ? accentColor : borderStroke,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            reached ? '✓ $label' : label,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: reached ? Colors.white : Colors.grey),
          ),
        ),
        const SizedBox(height: 2),
        Text('$targetValue', style: TextStyle(fontSize: 9, color: reached ? accentColor : Colors.grey)),
      ],
    );
  }
}

class _InfiniteMilestoneSection extends StatelessWidget {
  final int displayCount;
  final Color accentColor;
  final Color surfaceBg;
  final Color borderStroke;
  final Color primaryTextColor;

  const _InfiniteMilestoneSection({
    required this.displayCount,
    required this.accentColor,
    required this.surfaceBg,
    required this.borderStroke,
    required this.primaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: borderStroke)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Manevi Fazilet Menzilleri', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: primaryTextColor)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _InfiniteMilestoneCard(countText: '40 Okuma', title: 'Muhafız', isDone: displayCount >= 40, accentColor: accentColor, borderStroke: borderStroke, surfaceBg: surfaceBg),
              _InfiniteMilestoneCard(countText: '100 Okuma', title: 'Dost', isDone: displayCount >= 100, accentColor: accentColor, borderStroke: borderStroke, surfaceBg: surfaceBg),
              _InfiniteMilestoneCard(countText: '313 Okuma', title: 'Bedir', isDone: displayCount >= 313, accentColor: accentColor, borderStroke: borderStroke, surfaceBg: surfaceBg),
              _InfiniteMilestoneCard(countText: '1000 Okuma', title: 'Büyük Vird', isDone: displayCount >= 1000, accentColor: accentColor, borderStroke: borderStroke, surfaceBg: surfaceBg),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfiniteMilestoneCard extends StatelessWidget {
  final String countText;
  final String title;
  final bool isDone;
  final Color accentColor;
  final Color borderStroke;
  final Color surfaceBg;

  const _InfiniteMilestoneCard({
    required this.countText,
    required this.title,
    required this.isDone,
    required this.accentColor,
    required this.borderStroke,
    required this.surfaceBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: isDone ? accentColor.withValues(alpha: 0.15) : surfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDone ? accentColor : borderStroke),
      ),
      child: Column(
        children: [
          Text(isDone ? '✨' : '🔒', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDone ? accentColor : Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(countText, style: TextStyle(fontSize: 8.5, color: isDone ? accentColor.withValues(alpha: 0.8) : Colors.grey)),
        ],
      ),
    );
  }
}
