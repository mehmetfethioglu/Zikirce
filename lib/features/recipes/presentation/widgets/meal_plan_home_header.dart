import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

/// Compact week navigation bar with Planla trigger for progressive disclosure.
class MealPlanWeekHeaderRow extends StatelessWidget {
  final String weekLabel;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback? onGoToCurrentWeek;
  final VoidCallback onOpenSetup;

  const MealPlanWeekHeaderRow({
    super.key,
    required this.weekLabel,
    required this.onPreviousWeek,
    required this.onNextWeek,
    this.onGoToCurrentWeek,
    required this.onOpenSetup,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onPreviousWeek,
          icon: const Icon(Icons.chevron_left_rounded, size: 22),
          color: context.textSecondaryColor,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          tooltip: 'Önceki Hafta',
        ),
        Flexible(
          child: GestureDetector(
            onTap: onGoToCurrentWeek,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                weekLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onNextWeek,
          icon: const Icon(Icons.chevron_right_rounded, size: 22),
          color: context.textSecondaryColor,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          tooltip: 'Sonraki Hafta',
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onOpenSetup,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: context.pastelSageTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tune_rounded, size: 16, color: context.accentPrimary),
                const SizedBox(width: 5),
                Text(
                  'Planla',
                  style: TextStyle(
                    color: context.accentPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Borderless 7-day selector strip for the Yemek Listem home feed.
class MealPlanSevenDayStrip extends StatelessWidget {
  final List<DateTime> days;
  final String selectedDateIso;
  final String todayIso;
  final int Function(String dateIso) countForDate;
  final ValueChanged<String> onSelectDate;

  const MealPlanSevenDayStrip({
    super.key,
    required this.days,
    required this.selectedDateIso,
    required this.todayIso,
    required this.countForDate,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Row(
        children: days.map((day) {
          final iso = MealDateUtils.toIsoDate(day);
          final isSelected = iso == selectedDateIso;
          final isToday = iso == todayIso;
          final count = countForDate(iso);

          return Expanded(
            child: GestureDetector(
              onTap: () => onSelectDate(iso),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? context.accentPrimary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      MealDateUtils.weekdayShortLabel(day),
                      style: TextStyle(
                        color: isSelected
                            ? context.onAccentPrimary
                            : (isToday
                                ? context.accentPrimary
                                : context.textSecondaryColor),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        color: isSelected
                            ? context.onAccentPrimary
                            : context.textPrimaryColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: count > 0
                            ? (isSelected
                                ? context.onAccentPrimary
                                : context.accentPrimary)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Clean CTA card shown when the selected week has no planned meals yet.
class MealPlanEmptyWeekCard extends StatelessWidget {
  final bool isLoading;
  final int likedCount;
  final int dislikedCount;
  final VoidCallback onGenerateSmartWeek;
  final VoidCallback onOpenSetup;
  final VoidCallback? onOpenTasteSwipe;

  const MealPlanEmptyWeekCard({
    super.key,
    required this.isLoading,
    this.likedCount = 0,
    this.dislikedCount = 0,
    required this.onGenerateSmartWeek,
    required this.onOpenSetup,
    this.onOpenTasteSwipe,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasVotes = (likedCount + dislikedCount) > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Haftalık yemek listen henüz boş',
            style: TextStyle(color: context.textPrimaryColor, fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Kilerindeki ürünlere ve damak tadına göre 7 günlük sade bir plan oluştur.',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: isLoading ? null : onGenerateSmartWeek,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.accentPrimary,
                foregroundColor: context.onAccentPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
              child: const Text(
                'Akıllı Haftalık Liste Oluştur',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (onOpenTasteSwipe != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : onOpenTasteSwipe,
                style: OutlinedButton.styleFrom(
                  backgroundColor: context.pastelSageTint,
                  foregroundColor: context.accentPrimary,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                icon: const Icon(Icons.swipe_rounded, size: 17),
                label: Text(
                  hasVotes
                      ? 'Tercihleri Güncelle · 💚 $likedCount · 👎 $dislikedCount'
                      : 'Kaydırarak Seç & Planla',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: onOpenSetup,
              child: Text(
                'Kişi sayısı ve plan stilini seç',
                style: TextStyle(color: context.accentPrimary, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
