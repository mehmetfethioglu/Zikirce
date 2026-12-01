import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/share_utils.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../providers/prayer_providers.dart';
import '../../providers/ramadan_providers.dart';
import '../../providers/spiritual_calendar_providers.dart';

/// 30 günlük şehir bazlı çevrimdışı Ramazan imsakiyesi alt sayfası.
class RamadanImsakiyeSheet extends ConsumerWidget {
  const RamadanImsakiyeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RamadanImsakiyeSheet(),
    );
  }

  String _shortDate(DateTime d, bool isTr) {
    const tr = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    const en = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${isTr ? tr[d.month] : en[d.month]}';
  }

  void _shareImsakiyeCard(
    BuildContext context, {
    required String city,
    required List<ImsakiyeDayRow> rows,
    required bool isTr,
  }) {
    if (rows.isEmpty) return;
    final first = rows.first;
    final focus = rows.firstWhere((r) => r.isToday, orElse: () => first);
    final kadir = rows.firstWhere((r) => r.isKadirNight, orElse: () => rows.last);

    final summaryText = isTr
        ? '$city Ramazan İmsakiyesi • Başlangıç: ${_shortDate(first.date, true)} • '
            '${focus.ramadanDay}. Gün İmsak ${focus.imsak} / İftar ${focus.aksam} • '
            'Kadir Gecesi: ${_shortDate(kadir.date, true)}'
        : '$city Ramadan Timetable • Starts: ${_shortDate(first.date, false)} • '
            'Day ${focus.ramadanDay} Suhoor ${focus.imsak} / Iftar ${focus.aksam} • '
            'Laylat al-Qadr: ${_shortDate(kadir.date, false)}';

    ZikirSharePreviewModal.show(
      context: context,
      zikirName: isTr ? '$city Ramazan İmsakiyesi' : '$city Ramadan Timetable',
      arabicText: 'شَهْرُ رَمَضَانَ الَّذِي أُنزِلَ فِيهِ الْقُرْآنُ',
      virtue: summaryText,
      customSource: isTr ? 'Zikirce İmsakiye' : 'Zikirce Timetable',
      category: 'Ramazan',
      initialTheme: ZikirShareThemeData.themeForGoalOrTask(category: 'Ramazan'),
      initialShowCounterStats: false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final city = ref.watch(selectedCityProvider);
    final imsakiyeAsync = ref.watch(ramadanImsakiyeProvider);
    final ramadanYear = ref.watch(
      spiritualCalendarOverviewProvider.select((o) => o.ramadanStatus.startDate.year),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _ImsakiyeHeader(
              city: city,
              year: ramadanYear,
              isTr: isTr,
              colors: colors,
              onShareCard: () {
                final rows = imsakiyeAsync.valueOrNull ?? const <ImsakiyeDayRow>[];
                HapticService.selectionClick();
                _shareImsakiyeCard(
                  context,
                  city: city,
                  rows: rows,
                  isTr: isTr,
                );
              },
              onShareText: () {
                final rows = imsakiyeAsync.valueOrNull ?? const <ImsakiyeDayRow>[];
                if (rows.isEmpty) return;
                HapticService.selectionClick();
                final lines = rows
                    .map((r) =>
                        '${r.ramadanDay}. Gün (${_shortDate(r.date, isTr)}): İmsak ${r.imsak} • İftar ${r.aksam}')
                    .join('\n');
                ShareUtils.shareText(
                  '$city $ramadanYear ${isTr ? "Ramazan İmsakiyesi" : "Ramadan Timetable"}\n\n$lines',
                  context: context,
                );
              },
            ),
            const SizedBox(height: 10),
            _ImsakiyeTableHeader(isTr: isTr, colors: colors),
            const SizedBox(height: 6),
            Expanded(
              child: imsakiyeAsync.when(
                data: (rows) => ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (_, idx) => _ImsakiyeRowTile(
                    row: rows[idx],
                    shortDate: _shortDate(rows[idx].date, isTr),
                    isTr: isTr,
                    colors: colors,
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text(
                    err.toString(),
                    style: TextStyle(color: colors.secondaryTextAlt),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImsakiyeHeader extends StatelessWidget {
  final String city;
  final int year;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onShareCard;
  final VoidCallback onShareText;

  const _ImsakiyeHeader({
    required this.city,
    required this.year,
    required this.isTr,
    required this.colors,
    required this.onShareCard,
    required this.onShareText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isTr ? '$city Ramazan İmsakiyesi' : '$city Ramadan Timetable',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isTr ? '$year • Çevrimdışı Diyanet Hesaplı' : '$year • Offline Ready',
                style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: isTr ? 'Metin Paylaş' : 'Share Text',
          onPressed: onShareText,
          icon: Icon(Icons.copy_all_rounded, color: colors.secondaryTextAlt, size: 20),
        ),
        FilledButton.icon(
          onPressed: onShareCard,
          icon: const Icon(Icons.share_rounded, size: 15),
          label: Text(isTr ? 'Paylaş' : 'Share'),
          style: FilledButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _ImsakiyeTableHeader extends StatelessWidget {
  final bool isTr;
  final AppThemeColors colors;

  const _ImsakiyeTableHeader({required this.isTr, required this.colors});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: colors.secondaryTextAlt,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text(isTr ? 'Gün' : 'Day', style: style)),
          Expanded(child: Text(isTr ? 'Tarih' : 'Date', style: style)),
          SizedBox(width: 58, child: Text(isTr ? 'İmsak' : 'Suhoor', style: style, textAlign: TextAlign.center)),
          SizedBox(width: 58, child: Text(isTr ? 'İftar' : 'Iftar', style: style, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _ImsakiyeRowTile extends StatelessWidget {
  final ImsakiyeDayRow row;
  final String shortDate;
  final bool isTr;
  final AppThemeColors colors;

  const _ImsakiyeRowTile({
    required this.row,
    required this.shortDate,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF10B981);
    const gold = Color(0xFFD4A574);
    final highlight = row.isToday ? emerald : (row.isKadirNight ? gold : null);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: highlight != null
            ? highlight.withValues(alpha: 0.12)
            : colors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ?? colors.borderStroke.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              '${row.ramadanDay}.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: highlight ?? colors.primaryText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              row.isKadirNight
                  ? '$shortDate ⭐'
                  : (row.isToday
                      ? '$shortDate (${isTr ? "Bugün" : "Today"})'
                      : shortDate),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: colors.primaryText),
            ),
          ),
          SizedBox(
            width: 58,
            child: Text(
              row.imsak,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: colors.primaryText,
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: Text(
              row.aksam,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: highlight ?? colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
