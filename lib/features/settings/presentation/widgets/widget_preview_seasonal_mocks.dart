import 'package:flutter/material.dart';
import '../../../../core/services/prayer_times_models.dart';
import '../../../../core/services/widget_prayer_reflection_catalog.dart';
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

/// Zikirce Mint / Gerçek Siyah temalı, vakitlik ayet-hadisli modern İmsakiye widget önizlemesi.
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

  static final _previewTimings = PrayerTimings(
    fajr: '05:38',
    sunrise: '07:03',
    dhuhr: '13:15',
    asr: '16:28',
    maghrib: '18:54',
    isha: '20:14',
    date: '2026-12-03',
  );

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isTr = widget.isTr;
    final theme = isDark ? AppThemeColors.oledBlack : AppThemeColors.greenLight;
    final metaBg = isDark ? theme.cardBackground : theme.headerBackground;
    final reflection = WidgetPrayerReflectionCatalog.currentReflection(
      timings: _previewTimings,
      now: DateTime.now(),
      isTurkish: isTr,
      isSeasonal: true,
    );
    final metaLine = _showRamadanMode
        ? (isTr ? '15 Ramazan 1448 · İstanbul' : '15 Ramadan 1448 · Istanbul')
        : (isTr ? '18 Recep 1448 · İstanbul' : '18 Rajab 1448 · Istanbul');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.pageBackground,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.borderStroke),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/zikirce_logo.png',
                    width: 44,
                    height: 44,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reflection.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            color: theme.primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${reflection.source} · ${reflection.slotLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: theme.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: metaBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.borderStroke,
                    width: isDark ? 0.7 : 0.5,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        metaLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '03:42:18',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: theme.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TraditionalImsakiyePreviewTable(
                showRamadan: _showRamadanMode,
                isDark: isDark,
                isTr: isTr,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SeasonalMockModeSwitch(
          showRamadan: _showRamadanMode,
          isTr: isTr,
          isDark: isDark,
          onChanged: (v) => setState(() => _showRamadanMode = v),
        ),
      ],
    );
  }
}
