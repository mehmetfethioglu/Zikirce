import 'package:flutter/material.dart';

/// Modern çerçevesiz Tam Ekran İmsakiye önizlemesi ve mod değiştirici.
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
    final emerald = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final indigo = isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5);
    final rose = isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    final primary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final sampleRows = showRamadan
        ? [
            (day: '1', date: isTr ? '19 Şub Prş' : '19 Feb', im: '06:22', gn: '07:45', og: '13:21', ak: '18:47', ya: '20:06', today: false, kadir: false, eyyam: false),
            (day: '15', date: isTr ? '5 Mar Cum' : '5 Mar', im: '05:59', gn: '07:24', og: '13:18', ak: '19:03', ya: '20:22', today: true, kadir: false, eyyam: false),
            (day: '★27', date: isTr ? '17 Mar Sal' : '17 Mar', im: '05:37', gn: '07:03', og: '13:15', ak: '19:16', ya: '20:36', today: false, kadir: true, eyyam: false),
            (day: '29', date: isTr ? '19 Mar Prş' : '19 Mar', im: '05:33', gn: '07:00', og: '13:14', ak: '19:18', ya: '20:38', today: false, kadir: false, eyyam: false),
          ]
        : [
            (day: '1', date: isTr ? '11 Kas Çar' : '11 Nov', im: '06:08', gn: '07:38', og: '12:51', ak: '17:49', ya: '19:12', today: false, kadir: false, eyyam: false),
            (day: '☾15', date: isTr ? '25 Kas Çar' : '25 Nov', im: '06:22', gn: '07:53', og: '12:54', ak: '17:42', ya: '19:06', today: false, kadir: false, eyyam: true),
            (day: '21', date: isTr ? '1 Ara Sal' : '1 Dec', im: '06:34', gn: '08:05', og: '13:02', ak: '17:41', ya: '19:03', today: true, kadir: false, eyyam: false),
            (day: '29', date: isTr ? '9 Ara Çar' : '9 Dec', im: '06:40', gn: '08:11', og: '13:05', ak: '17:44', ya: '19:07', today: false, kadir: false, eyyam: false),
          ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Row(
            children: [
              _ColHead(isTr ? 'GÜN' : 'DAY', flex: 2, color: muted),
              _ColHead(isTr ? 'TARİH' : 'DATE', flex: 4, align: TextAlign.left, color: muted),
              _ColHead(isTr ? 'İMSAK' : 'FAJR', flex: 3, color: muted),
              _ColHead(isTr ? 'GÜNEŞ' : 'SUN', flex: 3, color: muted),
              _ColHead(isTr ? 'ÖĞLE' : 'DHUHR', flex: 3, color: muted),
              _ColHead(showRamadan ? (isTr ? 'İFTAR' : 'IFTAR') : (isTr ? 'AKŞAM' : 'MAGH'), flex: 3, color: muted),
              _ColHead(isTr ? 'YATSI' : 'ISHA', flex: 3, color: muted),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.7, color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
        const SizedBox(height: 3),
        for (int i = 0; i < sampleRows.length; i++)
          _ModernRowTile(
            row: sampleRows[i],
            idx: i,
            isDark: isDark,
            emerald: emerald,
            indigo: indigo,
            rose: rose,
            primary: primary,
            muted: muted,
          ),
        const SizedBox(height: 5),
        Text(
          showRamadan
              ? (isTr ? '4×7 / 4×8 Tam Ekranda 30 Gün • ★ Kadir Gecesi: 17 Mar' : 'Full 30-Day Timetable • ★ Laylat al-Qadr: 17 Mar')
              : (isTr ? '4×7 / 4×8 Tam Ekranda 29–30 Gün • ☾ 13-15 Eyyâm-ı Bîd' : 'Full 29–30 Day Timetable • ☾ 13-15 White Days'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: muted),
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
        style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

class _ModernRowTile extends StatelessWidget {
  final ({String day, String date, String im, String gn, String og, String ak, String ya, bool today, bool kadir, bool eyyam}) row;
  final int idx;
  final bool isDark;
  final Color emerald;
  final Color indigo;
  final Color rose;
  final Color primary;
  final Color muted;

  const _ModernRowTile({
    required this.row,
    required this.idx,
    required this.isDark,
    required this.emerald,
    required this.indigo,
    required this.rose,
    required this.primary,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final bg = row.today
        ? const Color(0xFF059669)
        : row.kadir
            ? (isDark ? const Color(0xFF2A141D) : const Color(0xFFFFF1F2))
            : (idx.isOdd ? (isDark ? const Color(0xFF131B26) : const Color(0xFFF2F5F9)) : Colors.transparent);

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(row.day, textAlign: TextAlign.center, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: row.today ? Colors.white : (row.kadir ? rose : (row.eyyam ? indigo : primary))))),
          Expanded(flex: 4, child: Text(row.date, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, fontWeight: row.today ? FontWeight.bold : FontWeight.w500, color: row.today ? Colors.white : muted))),
          Expanded(flex: 3, child: Text(row.im, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, fontFeatures: const [FontFeature.tabularFigures()], color: row.today ? Colors.white : emerald))),
          Expanded(flex: 3, child: Text(row.gn, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontFeatures: const [FontFeature.tabularFigures()], color: row.today ? Colors.white70 : muted))),
          Expanded(flex: 3, child: Text(row.og, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontFeatures: const [FontFeature.tabularFigures()], color: row.today ? Colors.white70 : muted))),
          Expanded(flex: 3, child: Text(row.ak, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, fontFeatures: const [FontFeature.tabularFigures()], color: row.today ? Colors.white : indigo))),
          Expanded(flex: 3, child: Text(row.ya, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, fontFeatures: const [FontFeature.tabularFigures()], color: row.today ? Colors.white : primary))),
        ],
      ),
    );
  }
}

class SeasonalMockModeSwitch extends StatelessWidget {
  final bool showRamadan;
  final bool isTr;
  final ValueChanged<bool> onChanged;

  const SeasonalMockModeSwitch({
    super.key,
    required this.showRamadan,
    required this.isTr,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF059669);
    const indigo = Color(0xFF4F46E5);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => onChanged(true),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: showRamadan ? emerald.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(isTr ? 'Ramazan (30 Gün)' : 'Ramadan (30-Day)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: showRamadan ? emerald : Colors.grey)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: InkWell(
            onTap: () => onChanged(false),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: !showRamadan ? indigo.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(isTr ? 'Hicri Aylık (29–30 Gün)' : 'Hijri Month (29–30d)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: !showRamadan ? indigo : Colors.grey)),
            ),
          ),
        ),
      ],
    );
  }
}
