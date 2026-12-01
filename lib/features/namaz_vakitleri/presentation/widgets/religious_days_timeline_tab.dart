import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../providers/spiritual_calendar_providers.dart';
import '../../services/religious_calendar_service.dart';
import 'religious_day_detail_sheet.dart';

/// Diyanet resmi dini günler zaman çizelgesi ve Eyyam-ı Biyd nafile oruç filtresi sekmesi.
class ReligiousDaysTimelineTab extends ConsumerStatefulWidget {
  const ReligiousDaysTimelineTab({super.key});

  @override
  ConsumerState<ReligiousDaysTimelineTab> createState() =>
      _ReligiousDaysTimelineTabState();
}

class _ReligiousDaysTimelineTabState
    extends ConsumerState<ReligiousDaysTimelineTab> {
  bool _includeVoluntaryFasts = false;

  String _formatDate(DateTime d, bool isTr) {
    const tr = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    const en = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${isTr ? tr[d.month] : en[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final offset = ref.watch(
      spiritualSeasonProvider.select((s) => s.hijriOffsetDays),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final rawEntries = <ReligiousDayEntry>[
      ...ReligiousCalendarService.getAnnualEntries(
        today.year,
        includeVoluntaryFasts: _includeVoluntaryFasts,
        hijriOffsetDays: offset,
      ),
      if (today.month >= 11)
        ...ReligiousCalendarService.getAnnualEntries(
          today.year + 1,
          includeVoluntaryFasts: false,
          hijriOffsetDays: offset,
        ).take(4),
    ];

    final entries = rawEntries
        .where((e) => !e.date.isBefore(today.subtract(const Duration(days: 7))))
        .take(16)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                isTr
                    ? 'Diyanet Resmi Takvimi (${today.year})'
                    : 'Official Calendar (${today.year})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
            ),
            FilterChip(
              selected: _includeVoluntaryFasts,
              onSelected: (val) {
                HapticService.selectionClick();
                setState(() => _includeVoluntaryFasts = val);
              },
              label: Text(
                isTr ? 'Eyyam-ı Biyd' : 'Ayyam al-Bid',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _includeVoluntaryFasts
                      ? Colors.white
                      : colors.secondaryTextAlt,
                ),
              ),
              selectedColor: colors.accent,
              backgroundColor: colors.pageBackground,
              side: BorderSide(color: colors.borderStroke),
              visualDensity: VisualDensity.compact,
              showCheckmark: false,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final entry in entries) ...[
          _ReligiousDayTile(
            entry: entry,
            today: today,
            formattedDate: _formatDate(entry.date, isTr),
            isTr: isTr,
            colors: colors,
            onTap: () {
              HapticService.selectionClick();
              ReligiousDayDetailSheet.show(context, entry: entry);
            },
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ReligiousDayTile extends StatelessWidget {
  final ReligiousDayEntry entry;
  final DateTime today;
  final String formattedDate;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _ReligiousDayTile({
    required this.entry,
    required this.today,
    required this.formattedDate,
    required this.isTr,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final diff = entry.date.difference(today).inDays;
    final isPast = diff < 0;
    final isToday = diff == 0;
    final String badgeText = isPast
        ? (isTr ? 'Geçti' : 'Passed')
        : (isToday
            ? (isTr ? 'Bugün' : 'Today')
            : (isTr ? '$diff gün' : '${diff}d'));

    final accentColor = entry.category == ReligiousDayCategory.kandil
        ? const Color(0xFFD4A574)
        : (entry.category == ReligiousDayCategory.ramadan
            ? const Color(0xFF10B981)
            : colors.accent);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isToday
                ? accentColor.withValues(alpha: 0.1)
                : colors.pageBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isToday
                  ? accentColor.withValues(alpha: 0.45)
                  : colors.borderStroke.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              Text(entry.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title(isTr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isPast
                            ? colors.secondaryTextAlt
                            : colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$formattedDate • ${entry.hijriLabel(isTr)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPast
                      ? colors.borderStroke.withValues(alpha: 0.35)
                      : accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isPast ? colors.secondaryTextAlt : accentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
