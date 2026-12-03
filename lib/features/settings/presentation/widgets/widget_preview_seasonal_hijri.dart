import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Modern Zikirce Mint / Gerçek Siyah İmsakiye önizleme tablosu ve mod değiştirici.
class TraditionalImsakiyePreviewTable extends StatelessWidget {
  final bool showRamadan;
  final bool isDark;
  final bool isTr;

  const TraditionalImsakiyePreviewTable({
    super.key,
    required this.showRamadan,
    required this.isDark,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final theme = isDark ? AppThemeColors.oledBlack : AppThemeColors.greenLight;
    final headerMuted = isDark ? theme.tertiaryText : theme.secondaryTextAlt;

    final sampleRows = showRamadan
        ? [
            (day: '14', date: isTr ? '4 Mar Çar' : '4 Mar', im: '06:01', gn: '07:26', og: '13:18', ak: '19:02', ya: '20:20', today: false, kadir: false, eyyam: false),
            (day: '15', date: isTr ? '5 Mar Prş' : '5 Mar', im: '05:59', gn: '07:24', og: '13:18', ak: '19:03', ya: '20:22', today: true, kadir: false, eyyam: false),
            (day: '16', date: isTr ? '6 Mar Cum' : '6 Mar', im: '05:57', gn: '07:22', og: '13:17', ak: '19:04', ya: '20:23', today: false, kadir: false, eyyam: false),
            (day: '★27', date: isTr ? '17 Mar Sal' : '17 Mar', im: '05:37', gn: '07:03', og: '13:15', ak: '19:16', ya: '20:36', today: false, kadir: true, eyyam: false),
          ]
        : [
            (day: '17', date: isTr ? '25 Ara Cum' : '25 Dec', im: '06:44', gn: '08:17', og: '13:09', ak: '17:45', ya: '19:09', today: false, kadir: false, eyyam: false),
            (day: '18', date: isTr ? '26 Ara Cmt' : '26 Dec', im: '06:44', gn: '08:17', og: '13:10', ak: '17:46', ya: '19:10', today: true, kadir: false, eyyam: false),
            (day: '19', date: isTr ? '27 Ara Paz' : '27 Dec', im: '06:44', gn: '08:17', og: '13:10', ak: '17:47', ya: '19:11', today: false, kadir: false, eyyam: false),
            (day: '☾15', date: isTr ? '22 Ara Sal' : '22 Dec', im: '06:43', gn: '08:16', og: '13:08', ak: '17:43', ya: '19:07', today: false, kadir: false, eyyam: true),
          ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Row(
            children: [
              _ColHead(isTr ? 'GÜN' : 'DAY', flex: 2, color: headerMuted),
              _ColHead(isTr ? 'TARİH' : 'DATE', flex: 4, align: TextAlign.left, color: headerMuted),
              _ColHead(isTr ? 'İMSAK' : 'FAJR', flex: 3, color: headerMuted),
              _ColHead(isTr ? 'GÜNEŞ' : 'SUN', flex: 3, color: headerMuted),
              _ColHead(isTr ? 'ÖĞLE' : 'DHUHR', flex: 3, color: headerMuted),
              _ColHead(showRamadan ? (isTr ? 'İFTAR' : 'IFTAR') : (isTr ? 'AKŞAM' : 'MAGH'), flex: 3, color: headerMuted),
              _ColHead(isTr ? 'YATSI' : 'ISHA', flex: 3, color: headerMuted),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.7, color: theme.borderStroke),
        const SizedBox(height: 4),
        for (int i = 0; i < sampleRows.length; i++)
          _ModernRowTile(
            row: sampleRows[i],
            idx: i,
            isDark: isDark,
            theme: theme,
          ),
      ],
    );
  }
}

class _ColHead extends StatelessWidget {
  final String text;
  final int flex;
  final TextAlign align;
  final Color color;

  const _ColHead(this.text, {required this.flex, required this.color, this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 9.2, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

class _ModernRowTile extends StatelessWidget {
  final ({String day, String date, String im, String gn, String og, String ak, String ya, bool today, bool kadir, bool eyyam}) row;
  final int idx;
  final bool isDark;
  final AppThemeColors theme;

  const _ModernRowTile({
    required this.row,
    required this.idx,
    required this.isDark,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final bg = row.today
        ? (isDark ? theme.cardBackgroundAlt : theme.accent)
        : row.kadir
            ? (isDark ? const Color(0xFF1C160A) : const Color(0xFFFEF7E6))
            : (idx.isOdd ? theme.cardBackground : theme.cardBackgroundAlt);

    final primary = theme.primaryText;
    final muted = isDark ? theme.tertiaryText : theme.secondaryTextAlt;
    final imsakColor = row.today
        ? (isDark ? theme.accent : Colors.white)
        : theme.accent;
    final aksamColor = row.today
        ? (isDark ? theme.accent : Colors.white)
        : (isDark ? theme.secondaryTextAlt : theme.secondaryText);
    final midColor = row.today
        ? (isDark ? theme.secondaryTextAlt : const Color(0xFFD7EFE6))
        : muted;
    final kadirColor = isDark ? theme.accent : const Color(0xFFB45309);
    final fontSize = row.today ? 12.0 : 10.2;

    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: EdgeInsets.symmetric(
        horizontal: 6,
        vertical: row.today ? 8.5 : 5.0,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(row.today ? 10 : 7),
        border: row.today && isDark
            ? Border.all(color: theme.accent, width: 1.4)
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              row.day,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                color: row.today
                    ? imsakColor
                    : (row.kadir
                        ? kadirColor
                        : (row.eyyam ? theme.accent : primary)),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              row.date,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: row.today ? 11.5 : 9.8,
                fontWeight: row.today ? FontWeight.bold : FontWeight.w500,
                color: row.today ? Colors.white : muted,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.im,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: imsakColor,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.gn,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: row.today ? FontWeight.w700 : FontWeight.normal,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: midColor,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.og,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: row.today ? FontWeight.w700 : FontWeight.normal,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: midColor,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.ak,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: aksamColor,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.ya,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: row.today ? Colors.white : primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SeasonalMockModeSwitch extends StatelessWidget {
  final bool showRamadan;
  final bool isTr;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const SeasonalMockModeSwitch({
    super.key,
    required this.showRamadan,
    required this.isTr,
    this.isDark = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = isDark ? AppThemeColors.oledBlack : AppThemeColors.greenLight;
    final activeColor = theme.accent;
    final inactiveColor = isDark ? theme.tertiaryText : theme.secondaryTextAlt;

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => onChanged(true),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: showRamadan ? activeColor.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: showRamadan ? activeColor.withValues(alpha: 0.45) : Colors.transparent,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                isTr ? 'Ramazan (30 Gün)' : 'Ramadan (30-Day)',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: showRamadan ? activeColor : inactiveColor),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: InkWell(
            onTap: () => onChanged(false),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: !showRamadan ? activeColor.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: !showRamadan ? activeColor.withValues(alpha: 0.45) : Colors.transparent,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                isTr ? 'Hicri Aylık (29–30 Gün)' : 'Hijri Month (29–30d)',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: !showRamadan ? activeColor : inactiveColor),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
