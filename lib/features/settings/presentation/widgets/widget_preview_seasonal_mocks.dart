import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'widget_preview_seasonal_hijri.dart';
import 'widget_preview_seasonal_rows.dart';

/// Dini Günler & Üç Aylar işlevsel ana ekran widget önizleme kartı.
class ReligiousDaysWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final bool isTr;

  const ReligiousDaysWidgetMock({
    super.key,
    required this.colors,
    required this.isDark,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    final bg = isDark ? const Color(0xFF0E1612) : const Color(0xFFFFFDF8);
    final border = isDark ? const Color(0xFF283A32) : const Color(0xFFE4D8C4);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1E2B27);
    final textSecondary =
        isDark ? const Color(0xFFA8B5B0) : const Color(0xFF5D6E68);
    final actionLabels = isTr
        ? const ['📅 Takvim', '🌙 Üç Aylar', '✨ İmsakiye']
        : const ['📅 Calendar', '🌙 3 Months', '✨ Timetable'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/images/zikirce_logo.png', width: 24, height: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isTr ? '18 Recep 1448' : '18 Rajab 1448', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textPrimary)),
                    Text(isTr ? '10 Ara 2026 • Üç Aylar' : '10 Dec 2026 • 3 Months', style: TextStyle(fontSize: 10, color: textSecondary)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                child: Text(isTr ? '9 GÜN' : '9 DAYS', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: gold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SeasonalMockThreeMonthsStepper(isDark: isDark, isTr: isTr, primaryText: textPrimary, mutedText: textSecondary),
          const SizedBox(height: 7),
          SeasonalMockUpcomingDayTile(emoji: '🌌', title: isTr ? 'Miraç Kandili' : 'Laylat al-Miraj', subtitle: isTr ? '19 Ara • 27 Recep' : '19 Dec • 27 Rajab', badge: isTr ? '9 GÜN' : '9D', highlight: true, isDark: isDark, primaryText: textPrimary, mutedText: textSecondary),
          SeasonalMockUpcomingDayTile(emoji: '🌕', title: isTr ? 'Berat Kandili' : 'Laylat al-Bara\'ah', subtitle: isTr ? '6 Oca • 15 Şaban' : '6 Jan • 15 Sha\'ban', badge: isTr ? '27 GÜN' : '27D', highlight: false, isDark: isDark, primaryText: textPrimary, mutedText: textSecondary),
          const SizedBox(height: 4),
          Row(
            children: [
              for (int i = 0; i < actionLabels.length; i++) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(color: gold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(9), border: Border.all(color: gold.withValues(alpha: 0.32))),
                    alignment: Alignment.center,
                    child: Text(actionLabels[i], style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textPrimary)),
                  ),
                ),
                if (i < actionLabels.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Zikirce logolu 3 günlük Ramazan imsakiyesi & Hicri 1 aylık vakit widget önizlemesi.
class RamadanCountdownWidgetMock extends StatefulWidget {
  final AppThemeColors colors;
  final bool isDark;
  final bool isTr;

  const RamadanCountdownWidgetMock({
    super.key,
    required this.colors,
    required this.isDark,
    required this.isTr,
  });

  @override
  State<RamadanCountdownWidgetMock> createState() =>
      _RamadanCountdownWidgetMockState();
}

class _RamadanCountdownWidgetMockState
    extends State<RamadanCountdownWidgetMock> {
  bool _showRamadanMode = true;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isTr = widget.isTr;
    final emerald = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final indigo = isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5);
    final pillBg = isDark ? const Color(0xFF17202C) : const Color(0xFFEEF2F6);
    final accentPillBg = isDark ? const Color(0xFF0E2B24) : const Color(0xFFE6F7F1);
    final bg = isDark ? const Color(0xFF0B0F14) : Colors.white;
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/images/zikirce_logo.png', width: 28, height: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _showRamadanMode
                          ? (isTr ? 'Ramazan İmsakiyesi' : 'Ramadan Timetable')
                          : (isTr ? 'Cemaziyelahir İmsakiyesi' : 'Jumada II Timetable'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: textPrimary),
                    ),
                    Text(
                      isTr ? 'İstanbul • 1448 Hicri' : 'Istanbul • 1448 AH',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9.5, color: textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: accentPillBg, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(_showRamadanMode ? (isTr ? 'İFTARA KALAN' : 'IFTAR') : (isTr ? 'İKİNDİ VAKTİ' : 'ASR'), style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: emerald)),
                    Text('03:42:18', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()], color: textPrimary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(10)), child: Column(children: [Text('İMSAK', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: textSecondary)), Text('05:38', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: emerald))]))),
              const SizedBox(width: 6),
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(10)), child: Column(children: [Text(_showRamadanMode ? 'İFTAR' : 'AKŞAM', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: textSecondary)), Text('18:54', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: indigo))]))),
              const SizedBox(width: 6),
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(10)), child: Column(children: [Text('GÜN', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: textSecondary)), Text(_showRamadanMode ? '15 / 30' : '21 / 29', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: textPrimary))]))),
            ],
          ),
          const SizedBox(height: 8),
          TraditionalImsakiyePreviewTable(showRamadan: _showRamadanMode, isDark: isDark, isTr: isTr),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(9)), alignment: Alignment.center, child: Text(isTr ? 'Vakitler' : 'Prayers', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textPrimary)))),
              const SizedBox(width: 6),
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(9)), alignment: Alignment.center, child: Text(isTr ? 'Üç Aylar' : '3 Months', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textPrimary)))),
              const SizedBox(width: 6),
              Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 5), decoration: BoxDecoration(color: accentPillBg, borderRadius: BorderRadius.circular(9)), alignment: Alignment.center, child: Text(isTr ? 'Tam Takvim' : 'Calendar', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: emerald)))),
            ],
          ),
          const SizedBox(height: 8),
          SeasonalMockModeSwitch(showRamadan: _showRamadanMode, isTr: isTr, onChanged: (v) => setState(() => _showRamadanMode = v)),
        ],
      ),
    );
  }
}
