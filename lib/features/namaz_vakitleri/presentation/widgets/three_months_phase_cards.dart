import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/models/religious_calendar_models.dart';
import 'religious_day_detail_sheet.dart';

/// Üç Aylar faz çubuğu (Recep · Şaban · Ramazan), dua kutusu ve kandil durakları.
class ThreeMonthsPhaseStepperCard extends StatelessWidget {
  final ThreeMonthsStatus status;
  final bool isTr;
  final AppThemeColors colors;

  const ThreeMonthsPhaseStepperCard({
    super.key,
    required this.status,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final months = [
      (idx: 1, title: isTr ? 'Recep' : 'Rajab', sub: isTr ? 'Tohum' : 'Seed'),
      (
        idx: 2,
        title: isTr ? 'Şaban' : 'Sha\'ban',
        sub: isTr ? 'Sulama' : 'Nurture',
      ),
      (
        idx: 3,
        title: isTr ? 'Ramazan' : 'Ramadan',
        sub: isTr ? 'Hasat' : 'Harvest',
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  status.isActive
                      ? (isTr
                          ? 'Üç Aylar İlerlemesi (${status.dayInSeason}/${status.totalSeasonDays})'
                          : 'Progress (${status.dayInSeason}/${status.totalSeasonDays})')
                      : (isTr
                          ? 'Üç Aylara ${status.daysUntilStart} Gün Kaldı'
                          : '${status.daysUntilStart} Days to Three Months'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
              ),
              Text(
                '${(status.progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFD4A574),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (int i = 0; i < months.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _MonthPhasePill(
                    title: months[i].title,
                    sub: months[i].sub,
                    isActive: status.currentMonthIndex == months[i].idx,
                    isCompleted: status.currentMonthIndex > months[i].idx,
                    colors: colors,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthPhasePill extends StatelessWidget {
  final String title;
  final String sub;
  final bool isActive;
  final bool isCompleted;
  final AppThemeColors colors;

  const _MonthPhasePill({
    required this.title,
    required this.sub,
    required this.isActive,
    required this.isCompleted,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4A574);
    final bg = isActive
        ? gold.withValues(alpha: 0.18)
        : (isCompleted
            ? colors.accent.withValues(alpha: 0.12)
            : colors.cardBackground);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isActive ? gold : colors.borderStroke),
      ),
      child: Column(
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: colors.secondaryTextAlt),
          ),
        ],
      ),
    );
  }
}

class ThreeMonthsDuaBox extends StatelessWidget {
  final bool isTr;
  final AppThemeColors colors;

  const ThreeMonthsDuaBox({
    super.key,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFD4A574).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranStyleArabicText(
            text: 'اللَّهُمَّ بَارِكْ لَنَا فِي رَجَبٍ وَشَعْبَانَ وَبَلِّغْنَا رَمَضَانَ',
            fontSize: 21,
            height: 2.0,
            color: colors.primaryText,
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 6),
          Text(
            isTr
                ? '“Allah’ım! Recep ve Şaban’ı bize mübarek kıl ve bizi Ramazan’a ulaştır.”'
                : '“O Allah, bless us in Rajab and Sha\'ban and allow us to reach Ramadan.”',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: colors.secondaryTextAlt,
            ),
          ),
        ],
      ),
    );
  }
}

class KandilMilestonesStrip extends StatelessWidget {
  final List<ReligiousDayEntry> milestones;
  final bool isTr;
  final AppThemeColors colors;

  const KandilMilestonesStrip({
    super.key,
    required this.milestones,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    if (milestones.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr ? 'Mübarek Geceler' : 'Sacred Nights',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final m in milestones)
              ActionChip(
                avatar: Text(m.emoji),
                label: Text(
                  '${m.title(isTr)} (${m.date.day}.${m.date.month})',
                  style: TextStyle(fontSize: 11.5, color: colors.primaryText),
                ),
                backgroundColor: colors.pageBackground,
                side: BorderSide(color: colors.borderStroke),
                onPressed: () {
                  HapticService.selectionClick();
                  ReligiousDayDetailSheet.show(context, entry: m);
                },
              ),
          ],
        ),
      ],
    );
  }
}
