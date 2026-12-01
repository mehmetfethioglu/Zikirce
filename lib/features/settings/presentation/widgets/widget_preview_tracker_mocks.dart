import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/hijri_calendar.dart';

/// 6. Hicri Takvim (2x2) önizleme mock'u.
class HijriCalendarWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const HijriCalendarWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hijri = HijriDate.fromGregorian(now);
    const dayNames = ['PAZARTESİ', 'SALI', 'ÇARŞAMBA', 'PERŞEMBE', 'CUMA', 'CUMARTESİ', 'PAZAR'];
    final dayName = dayNames[(now.weekday - 1) % 7];
    const monthsTr = ['OCAK', 'ŞUBAT', 'MART', 'NİSAN', 'MAYIS', 'HAZİRAN', 'TEMMUZ', 'AĞUSTOS', 'EYLÜL', 'EKİM', 'KASIM', 'ARALIK'];
    final gregDate = '${now.day} ${monthsTr[now.month - 1]} ${now.year}';

    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          Text(dayName, style: const TextStyle(color: Color(0xFFB45309), fontSize: 10, fontWeight: FontWeight.bold)),
          Text('${hijri.day}', style: TextStyle(color: colors.primaryText, fontSize: 40, fontWeight: FontWeight.bold)),
          Text('${hijri.monthName.toUpperCase()} ${hijri.year}', style: const TextStyle(color: Color(0xFFB45309), fontSize: 10, fontWeight: FontWeight.bold)),
          const Divider(height: 12),
          Text(gregDate, style: TextStyle(color: colors.secondaryTextAlt, fontSize: 8, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// 7. Namaz & Kaza Takibi (4x1 / 4x2) önizleme mock'u.
class KazaTrackerWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const KazaTrackerWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : const Color(0xFFF7F1E5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('KAZA BORÇLARIM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              Text('Toplam: 0', style: TextStyle(color: Color(0xFFD93025), fontWeight: FontWeight.bold, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _KazaPrayerMiniPill(name: 'Sabah', count: 0, colors: colors, isDark: isDark),
              _KazaPrayerMiniPill(name: 'Öğle', count: 0, colors: colors, isDark: isDark),
              _KazaPrayerMiniPill(name: 'İkindi', count: 0, colors: colors, isDark: isDark),
              _KazaPrayerMiniPill(name: 'Akşam', count: 0, colors: colors, isDark: isDark),
              _KazaPrayerMiniPill(name: 'Yatsı', count: 0, colors: colors, isDark: isDark),
            ],
          ),
        ],
      ),
    );
  }
}

class _KazaPrayerMiniPill extends StatelessWidget {
  final String name;
  final int count;
  final AppThemeColors colors;
  final bool isDark;

  const _KazaPrayerMiniPill({
    required this.name,
    required this.count,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF18181B) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.borderStroke),
        ),
        child: Column(
          children: [
            Text(name, style: TextStyle(color: colors.secondaryTextAlt, fontSize: 8, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('$count', style: TextStyle(color: colors.primaryText, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

/// 8. Manevi Kalp Sağlığı (2x2) önizleme mock'u.
class SpiritualHeartHealthWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const SpiritualHeartHealthWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          Text('34.797', style: TextStyle(color: colors.primaryText, fontSize: 24, fontWeight: FontWeight.bold)),
          Text('Kalp Sağlığı', style: TextStyle(color: colors.primaryText, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            height: 35,
            decoration: BoxDecoration(
              color: const Color(0xFFE64A19).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text('📈 Haftalık Trend', style: TextStyle(color: Color(0xFFE64A19), fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 9. Günlük Seri & Zikirmatik (2x2) önizleme mock'u.
class DailyStreakWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const DailyStreakWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.accent.withValues(alpha: 0.15),
              border: Border.all(color: colors.accent),
            ),
            child: Center(
              child: Text('26', style: TextStyle(color: colors.primaryText, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 6),
          Text('Harika Gidiyorsun!', style: TextStyle(color: colors.primaryText, fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              7,
              (i) => Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < 5 ? const Color(0xFF10B981) : colors.borderStroke,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
