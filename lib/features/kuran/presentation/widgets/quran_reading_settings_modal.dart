import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/widgets/tv_focusable.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/kuran_providers.dart';
import 'quran_reading_settings_font_section.dart';
import 'quran_reading_settings_meal_section.dart';
import 'tafseer_bottom_sheet.dart';

/// TV Kumandası (D-Pad) ve Dokunmatik uyumlu Kur'an hat, boyut ve okuma ayarları modalı.
class QuranReadingSettingsModal {
  static Future<void> show(
    BuildContext context, {
    required bool isDark,
    VoidCallback? onOpenTafseerReader,
  }) async {
    final theme = QuranReadingModalTheme.of(isDark);
    await showDialog<void>(
      context: context,
      builder: (_) => _QuranReadingSettingsDialog(
        hostContext: context,
        theme: theme,
        onOpenTafseerReader: onOpenTafseerReader,
      ),
    );
  }
}

class _QuranReadingSettingsDialog extends ConsumerWidget {
  final BuildContext hostContext;
  final QuranReadingModalTheme theme;
  final VoidCallback? onOpenTafseerReader;

  const _QuranReadingSettingsDialog({
    required this.hostContext,
    required this.theme,
    this.onOpenTafseerReader,
  });

  void _setArabicSize(WidgetRef ref, double newSize) {
    final clamped = newSize.clamp(20.0, 64.0);
    ref.read(quranFontSizeProvider.notifier).setFontSize(clamped);
    ref.read(kuranFontSettingsProvider.notifier).setArabicFontSize(clamped);
  }

  void _setArabicLineHeight(WidgetRef ref, double newLh) {
    final clamped = newLh.clamp(1.3, 2.5);
    ref.read(quranLineHeightProvider.notifier).setLineHeight(clamped);
    ref.read(kuranFontSettingsProvider.notifier).setLineHeight(clamped);
  }

  void _resetDefaults(WidgetRef ref, bool isBoldArabic) {
    _setArabicSize(ref, 34.0);
    _setArabicLineHeight(ref, 2.0);
    ref.read(quranFontFamilyProvider.notifier).setFont('AmasyaAbay');
    ref.read(kuranFontSettingsProvider.notifier).setMealFontSize(18.0);
    if (isBoldArabic) {
      ref.read(userSettingsProvider.notifier).toggleBoldArabic(false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isTvModeProvider);
    final arSize = ref.watch(quranFontSizeProvider);
    final fontFamily = ref.watch(quranFontFamilyProvider);
    final lineHeight = ref.watch(quranLineHeightProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);
    final kuranFonts = ref.watch(kuranFontSettingsProvider);

    return Dialog(
      backgroundColor: theme.bgColor,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isTv ? 56 : 16,
        vertical: isTv ? 22 : 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: theme.goldBorder.withValues(alpha: 0.55), width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ModalHeaderBar(
                theme: theme,
                isTv: isTv,
                onReset: () => _resetDefaults(ref, isBoldArabic),
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 12),
              _LivePreviewCard(
                theme: theme,
                fontFamily: fontFamily,
                arSize: arSize,
                mealFontSize: kuranFonts.mealFontSize,
                lineHeight: lineHeight,
                isBoldArabic: isBoldArabic,
                highlightDivine: highlightDivine,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _ModalControlsScrollBody(
                  hostContext: hostContext,
                  theme: theme,
                  onSetArabicSize: (s) => _setArabicSize(ref, s),
                  onSetArabicLineHeight: (h) => _setArabicLineHeight(ref, h),
                  onOpenTafseerReader: onOpenTafseerReader,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModalControlsScrollBody extends ConsumerWidget {
  final BuildContext hostContext;
  final QuranReadingModalTheme theme;
  final ValueChanged<double> onSetArabicSize;
  final ValueChanged<double> onSetArabicLineHeight;
  final VoidCallback? onOpenTafseerReader;

  const _ModalControlsScrollBody({
    required this.hostContext,
    required this.theme,
    required this.onSetArabicSize,
    required this.onSetArabicLineHeight,
    this.onOpenTafseerReader,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isTvModeProvider);
    final arSize = ref.watch(quranFontSizeProvider);
    final fontFamily = ref.watch(quranFontFamilyProvider);
    final lineHeight = ref.watch(quranLineHeightProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);
    final kuranFonts = ref.watch(kuranFontSettingsProvider);
    final activeMealInfo =
        MealService.getSourceInfo(ref.watch(activeMealSourceProvider));
    final isComparing = ref.watch(isMealComparisonEnabledProvider);
    final showTranslit = ref.watch(showTransliterationProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranReadingArabicFontSizeSection(
            theme: theme,
            arSize: arSize,
            isTv: isTv,
            onSetArabicSize: onSetArabicSize,
          ),
          const SizedBox(height: 10),
          QuranReadingFontFamilySection(
            theme: theme,
            fontFamily: fontFamily,
            onSelectFont: (f) => ref.read(quranFontFamilyProvider.notifier).setFont(f),
          ),
          const SizedBox(height: 10),
          QuranReadingSpacingAndMealSizeCard(
            theme: theme,
            lineHeight: lineHeight,
            mealFontSize: kuranFonts.mealFontSize,
            onSetLineHeight: onSetArabicLineHeight,
            onSetMealFontSize: (s) =>
                ref.read(kuranFontSettingsProvider.notifier).setMealFontSize(s),
          ),
          const SizedBox(height: 10),
          QuranReadingTogglesAndLibrarySection(
            theme: theme,
            isTv: isTv,
            isBoldArabic: isBoldArabic,
            highlightDivine: highlightDivine,
            isComparing: isComparing,
            showTranslit: showTranslit,
            activeMealInfo: activeMealInfo,
            onToggleBoldArabic: () =>
                ref.read(userSettingsProvider.notifier).toggleBoldArabic(!isBoldArabic),
            onToggleDivine: () => ref.read(highlightDivineWordsProvider.notifier).toggle(),
            onToggleCompare: () =>
                ref.read(isMealComparisonEnabledProvider.notifier).state = !isComparing,
            onToggleTranslit: () =>
                ref.read(showTransliterationProvider.notifier).toggle(!showTranslit),
            onOpenTafseerLibrary: onOpenTafseerReader != null
                ? () {
                    Navigator.of(context).pop();
                    TafseerLibraryManagerSheet.show(
                      hostContext,
                      onOpenTafseerReader: onOpenTafseerReader,
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _ModalHeaderBar extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final bool isTv;
  final VoidCallback onReset;
  final VoidCallback onClose;

  const _ModalHeaderBar({
    required this.theme,
    required this.isTv,
    required this.onReset,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.text_fields_rounded, color: theme.accentColor, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Kur’ân-ı Kerîm Hat, Boyut & Görünüm Ayarları',
            style: TextStyle(fontFamily: 'Outfit', fontSize: isTv ? 19 : 17, fontWeight: FontWeight.w900, color: theme.textColor),
          ),
        ),
        TvFocusable(
          borderRadius: 12,
          onPressed: onReset,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text('↺ Varsayılan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: theme.accentColor)),
        ),
        const SizedBox(width: 8),
        TvFocusable(
          borderRadius: 12,
          onPressed: onClose,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text('✕ Kapat', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.subColor)),
        ),
      ],
    );
  }
}

class _LivePreviewCard extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final String fontFamily;
  final double arSize;
  final double mealFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivine;

  const _LivePreviewCard({
    required this.theme,
    required this.fontFamily,
    required this.arSize,
    required this.mealFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivine,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: theme.isDark ? const Color(0xFF101317) : const Color(0xFFFBF7EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.goldBorder.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴿١﴾',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: arSize.clamp(22.0, 48.0),
              fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
              height: (lineHeight * 0.75).clamp(1.2, 1.8),
              color: highlightDivine
                  ? (theme.isDark ? const Color(0xFFFFD56B) : const Color(0xFF1E2B27))
                  : theme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rahmân ve Rahîm olan Allah’ın adıyla. (${arSize.toInt()} pt • $fontFamily)',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: mealFontSize.clamp(13.0, 22.0), color: theme.subColor, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
