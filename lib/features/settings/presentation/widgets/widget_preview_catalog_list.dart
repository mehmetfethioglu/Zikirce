import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'widget_preview_kulliyat_mock.dart';
import 'widget_preview_prayer_mocks.dart';
import 'widget_preview_seasonal_mocks.dart';
import 'widget_preview_shell_cards.dart';
import 'widget_preview_tracker_mocks.dart';

/// 10 ana ekran widget önizleme kartı ve ekleme rehberini listeleyen gövde.
class WidgetPreviewCatalogList extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isDark;

  const WidgetPreviewCatalogList({
    super.key,
    required this.colors,
    required this.l10n,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        WidgetPreviewInfoBanner(colors: colors, l10n: l10n),
        const SizedBox(height: 16),
        _PrayerPreviewCardsSection(colors: colors, l10n: l10n, isDark: isDark),
        const SizedBox(height: 16),
        _TrackerAndLibraryPreviewCardsSection(
          colors: colors,
          l10n: l10n,
          isDark: isDark,
        ),
        const SizedBox(height: 16),
        _SeasonalPreviewCardsSection(
          colors: colors,
          l10n: l10n,
          isDark: isDark,
        ),
        const SizedBox(height: 24),
        WidgetPreviewHowToAddGuide(colors: colors, l10n: l10n),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _PrayerPreviewCardsSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isDark;

  const _PrayerPreviewCardsSection({
    required this.colors,
    required this.l10n,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        WidgetPreviewCard(
          title: l10n.isTurkish ? '1. Namaz Vakitleri (Büyük Tablo)' : '1. Prayer Times (Large Table)',
          sizeLabel: '4x2 / 4x3',
          description: l10n.isTurkish
              ? 'Tüm namaz vakitlerini, aktif vaktin geri sayımını ve Hicri tarihi gösterir.'
              : 'Shows all prayer times, active prayer countdown, and Hijri date.',
          colors: colors,
          child: PrayerTimesTableWidgetMock(colors: colors),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '2. Namaz Vakitleri (Mini Şerit)' : '2. Prayer Times (Mini Banner)',
          sizeLabel: '4x1 / 2x1',
          description: l10n.isTurkish
              ? 'Sonraki vakti ve kalan canlı süreyi tek satırda gösterir.'
              : 'Displays the next prayer and live countdown in a compact bar.',
          colors: colors,
          child: const PrayerTimesMiniWidgetMock(),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '3. Vakit Sayacı (Dairesel Halka)' : '3. Prayer Countdown (Circular Ring)',
          sizeLabel: '2x2',
          description: l10n.isTurkish
              ? 'Fıkhi renk skalalı dinamik ilerleme halkası ve 60 çentikli sayaç.'
              : 'Concentric circular progress ring with fiqh colors and countdown.',
          colors: colors,
          child: PrayerCountdownWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '4. Dijital Saat Vakitleri' : '4. Digital Clock & Prayers',
          sizeLabel: '2x2 / 3x2',
          description: l10n.isTurkish
              ? 'Büyük dijital saat, yönelme vakti ve anlık geri sayım.'
              : 'Large digital TextClock, target prayer name and countdown.',
          colors: colors,
          child: DigitalClockWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '5. Selçuklu Yıldızı & Tesbih Analog Saat' : '5. Seljuk Star & Tasbih Analog Clock',
          sizeLabel: '2x2 / 3x3',
          description: l10n.isTurkish
              ? 'Zikirce logosundaki 8 köşeli yuvarlatılmış Selçuklu yıldızı ve tesbih çerçevesi, 12-3-6-9 rakamları ve en altta zarif canlı geri sayım sayacı.'
              : 'Zikirce 8-pointed rounded Seljuk star & tasbih frame, 12-3-6-9 numerals, and an elegant live countdown timer at the bottom.',
          colors: colors,
          child: AnalogClockWidgetMock(isDark: isDark),
        ),
      ],
    );
  }
}

class _TrackerAndLibraryPreviewCardsSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isDark;

  const _TrackerAndLibraryPreviewCardsSection({
    required this.colors,
    required this.l10n,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        WidgetPreviewCard(
          title: l10n.isTurkish ? '6. Hicri Takvim' : '6. Hijri Calendar',
          sizeLabel: '2x2 / 3x2',
          description: l10n.isTurkish
              ? 'Günün Hicri günü, ayı, yılı ve Miladi takvim eşleştirmesi.'
              : 'Large Hijri day number, Hijri month/year and Gregorian date.',
          colors: colors,
          child: HijriCalendarWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '7. Namaz & Kaza Takibi (Hızlı Azaltma)' : '7. Kaza Prayer Tracker (Interactive)',
          sizeLabel: '4x1 / 4x2',
          description: l10n.isTurkish
              ? 'Kaza borçlarınızı takip edin ve ana ekrandan tek tıkla kaza düşün.'
              : 'Track kaza debts and decrement directly from your home screen.',
          colors: colors,
          child: KazaTrackerWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '8. Manevi Kalp Sağlığı' : '8. Spiritual Heart Health',
          sizeLabel: '2x2 / 3x2',
          description: l10n.isTurkish
              ? 'Bugünkü toplam zikir adedi ve haftalık zikir hareket eğrisi.'
              : 'Today\'s total dhikrs and weekly Bezier trend curve.',
          colors: colors,
          child: SpiritualHeartHealthWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '9. Günlük Seri & Zikirmatik' : '9. Daily Streak & Dhikr',
          sizeLabel: '2x2 / 3x2',
          description: l10n.isTurkish
              ? 'Günlük ibadet seriniz, kutlama konfetileri ve 7 günlük durum.'
              : 'Daily streak count, celebration confetti, and 7-day capsule row.',
          colors: colors,
          child: DailyStreakWidgetMock(colors: colors, isDark: isDark),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: l10n.isTurkish ? '10. Külliyat & Okuma Rafı' : '10. Islamic Library & Reading Shelf',
          sizeLabel: '4x2 / 2x2',
          description: l10n.isTurkish
              ? 'Tahrir klasik cilt rafınız, son okunan eserin sayfası, okuma yüzdesi ve tek tıkla okumaya devam etme kartı.'
              : 'Classical leather-bound bookshelf, active book page progress, and one-tap resume reading.',
          colors: colors,
          child: KulliyatBookshelfWidgetMock(colors: colors, isDark: isDark, l10n: l10n),
        ),
      ],
    );
  }
}

class _SeasonalPreviewCardsSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isDark;

  const _SeasonalPreviewCardsSection({
    required this.colors,
    required this.l10n,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isTr = l10n.isTurkish;
    return Column(
      children: [
        WidgetPreviewCard(
          title: isTr
              ? '11. Dini Günler & Üç Aylar Ajandası'
              : '11. Sacred Days & Three Months Agenda',
          sizeLabel: '4x2 / 4x3',
          description: isTr
              ? 'Zikirce logolu, Recep-Şaban-Ramazan faz çubuklu, yaklaşan 3 dini günü ve hızlı erişim butonlarını gösterir.'
              : 'Shows Zikirce emblem, Three Months stepper, next 3 sacred days, and quick action buttons.',
          colors: colors,
          child: ReligiousDaysWidgetMock(
            colors: colors,
            isDark: isDark,
            isTr: isTr,
          ),
        ),
        const SizedBox(height: 16),
        WidgetPreviewCard(
          title: isTr
              ? '12. Zikirce Modern Tam Ekran İmsakiye'
              : '12. Zikirce Modern Full-Screen Imsakiye',
          sizeLabel: '4x7 / 4x8',
          description: isTr
              ? 'Çerçevesiz, serin zümrüt-indigo paletli 30 günlük Ramazan ve Hicri aylık 6 vakitli tam ekran imsakiye, odak şeridi ve hızlı erişim çubuğu.'
              : 'Frameless modern cool emerald-indigo full-screen 29–30 day 6-prayer timetable with Today focus strip and quick action dock.',
          colors: colors,
          child: RamadanCountdownWidgetMock(
            colors: colors,
            isDark: isDark,
            isTr: isTr,
          ),
        ),
      ],
    );
  }
}
