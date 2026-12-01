import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/hijri_calendar.dart';
import '../../../namaz_vakitleri/presentation/widgets/analog_prayer_clock.dart';

/// 1. Namaz Vakitleri Büyük Tablo (4x2 / 4x3) önizleme mock'u.
class PrayerTimesTableWidgetMock extends StatelessWidget {
  final AppThemeColors colors;

  const PrayerTimesTableWidgetMock({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    final hijri = HijriDate.fromGregorian(DateTime.now());
    final hijriStr = '${hijri.day} ${hijri.monthName} ${hijri.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF161D30), Color(0xFF0A0B12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('İstanbul', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              Text(hijriStr, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0x20F59E0B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFBBF24)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('AKŞAMA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                Text('17:44  •  01:23:45', style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              _PrayerTimeMiniPill(name: 'İmsak', time: '04:12'),
              _PrayerTimeMiniPill(name: 'Güneş', time: '05:48'),
              _PrayerTimeMiniPill(name: 'Öğle', time: '13:08'),
            ],
          ),
          const SizedBox(height: 4),
          const Row(
            children: [
              _PrayerTimeMiniPill(name: 'İkindi', time: '16:54'),
              _PrayerTimeMiniPill(name: 'Akşam', time: '20:18', isActive: true),
              _PrayerTimeMiniPill(name: 'Yatsı', time: '21:46'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerTimeMiniPill extends StatelessWidget {
  final String name;
  final String time;
  final bool isActive;

  const _PrayerTimeMiniPill({
    required this.name,
    required this.time,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        decoration: BoxDecoration(
          color: isActive ? const Color(0x20F59E0B) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: isActive ? Border.all(color: const Color(0xFFFBBF24), width: 1) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
            Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 9)),
          ],
        ),
      ),
    );
  }
}

/// 2. Namaz Vakitleri Mini Şerit (4x1 / 2x1) önizleme mock'u.
class PrayerTimesMiniWidgetMock extends StatelessWidget {
  const PrayerTimesMiniWidgetMock({super.key});

  @override
  Widget build(BuildContext context) {
    final hijri = HijriDate.fromGregorian(DateTime.now());
    final hijriStr = '${hijri.day} ${hijri.monthName} ${hijri.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF161D30), Color(0xFF0A0B12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('İstanbul', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              Text(hijriStr, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
            ],
          ),
          const Column(
            children: [
              Text('Sonraki Namaz', style: TextStyle(color: Color(0xFF64748B), fontSize: 9)),
              Text('Akşam', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('17:44', style: TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold, fontSize: 14)),
              Text('01:23:45', style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }
}

/// 3. Vakit Sayacı Dairesel Halka (2x2) önizleme mock'u.
class PrayerCountdownWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const PrayerCountdownWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A120B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: CircularProgressIndicator(
              value: 0.65,
              strokeWidth: 8,
              backgroundColor: isDark ? const Color(0xFF2A2520) : const Color(0xFFF2E6D9),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('AKŞAMA', style: TextStyle(color: Color(0xFFB45309), fontSize: 10, fontWeight: FontWeight.bold)),
              Text('01:23:45', style: TextStyle(color: colors.primaryText, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

/// 4. Dijital Saat Vakitleri (2x2 / 3x2) önizleme mock'u.
class DigitalClockWidgetMock extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;

  const DigitalClockWidgetMock({super.key, required this.colors, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        children: [
          const Text('AKŞAMA', style: TextStyle(color: Color(0xFFB45309), fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          const Text('01:23:45', style: TextStyle(color: Color(0xFFB45309), fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('16:20', style: TextStyle(color: colors.primaryText, fontSize: 28, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// 5. Selçuklu Yıldızı & Tesbih Analog Saat (2x2 / 3x3) önizleme mock'u.
class AnalogClockWidgetMock extends StatelessWidget {
  final bool isDark;

  const AnalogClockWidgetMock({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 156,
      height: 156,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: AnalogPrayerClock(size: 156, isDark: isDark),
    );
  }
}
