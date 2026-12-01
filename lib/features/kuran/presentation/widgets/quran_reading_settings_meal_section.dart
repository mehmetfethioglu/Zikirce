import 'package:flutter/material.dart';

import '../../../../core/services/meal_service.dart';
import '../../../../core/widgets/tv_focusable.dart';
import 'quran_reading_settings_font_section.dart';

/// Satır aralığı ve Türkçe meâl punto ayarı kartı.
class QuranReadingSpacingAndMealSizeCard extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final double lineHeight;
  final double mealFontSize;
  final ValueChanged<double> onSetLineHeight;
  final ValueChanged<double> onSetMealFontSize;

  const QuranReadingSpacingAndMealSizeCard({
    super.key,
    required this.theme,
    required this.lineHeight,
    required this.mealFontSize,
    required this.onSetLineHeight,
    required this.onSetMealFontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _AdjustMetricRow(
            label: 'Satır Aralığı: ${lineHeight.toStringAsFixed(1)}x',
            minusText: '− Daralt',
            plusText: '+ Genişlet',
            theme: theme,
            onMinus: () => onSetLineHeight(lineHeight - 0.1),
            onPlus: () => onSetLineHeight(lineHeight + 0.1),
          ),
          const SizedBox(height: 10),
          _AdjustMetricRow(
            label: 'Türkçe Meâl Yazı Boyutu: ${mealFontSize.toInt()} pt',
            minusText: '− Küçült',
            plusText: '+ Büyüt',
            theme: theme,
            onMinus: () => onSetMealFontSize(mealFontSize - 1.0),
            onPlus: () => onSetMealFontSize(mealFontSize + 1.0),
          ),
        ],
      ),
    );
  }
}

class _AdjustMetricRow extends StatelessWidget {
  final String label;
  final String minusText;
  final String plusText;
  final QuranReadingModalTheme theme;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _AdjustMetricRow({
    required this.label,
    required this.minusText,
    required this.plusText,
    required this.theme,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: theme.textColor),
          ),
        ),
        _BorderedAdjustButton(text: minusText, theme: theme, onPressed: onMinus),
        const SizedBox(width: 8),
        _BorderedAdjustButton(text: plusText, theme: theme, onPressed: onPlus),
      ],
    );
  }
}

class _BorderedAdjustButton extends StatelessWidget {
  final String text;
  final QuranReadingModalTheme theme;
  final VoidCallback onPressed;

  const _BorderedAdjustButton({
    required this.text,
    required this.theme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 10,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: theme.bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.goldBorder.withValues(alpha: 0.45)),
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: theme.textColor),
        ),
      ),
    );
  }
}

/// Kalın hat, Lafzatullah, Meâl karşılaştırma, okunuş anahtarları ve tefsir kütüphanesi kartı.
class QuranReadingTogglesAndLibrarySection extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final bool isTv;
  final bool isBoldArabic;
  final bool highlightDivine;
  final bool isComparing;
  final bool showTranslit;
  final MealSourceInfo activeMealInfo;
  final VoidCallback onToggleBoldArabic;
  final VoidCallback onToggleDivine;
  final VoidCallback onToggleCompare;
  final VoidCallback onToggleTranslit;
  final VoidCallback? onOpenTafseerLibrary;

  const QuranReadingTogglesAndLibrarySection({
    super.key,
    required this.theme,
    required this.isTv,
    required this.isBoldArabic,
    required this.highlightDivine,
    required this.isComparing,
    required this.showTranslit,
    required this.activeMealInfo,
    required this.onToggleBoldArabic,
    required this.onToggleDivine,
    required this.onToggleCompare,
    required this.onToggleTranslit,
    this.onOpenTafseerLibrary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ModalToggleChip(
                active: isBoldArabic,
                activeText: '✓ Kalın Arapça Hat: Açık',
                inactiveText: 'Kalın Arapça Hat: Kapalı',
                theme: theme,
                onPressed: onToggleBoldArabic,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModalToggleChip(
                active: highlightDivine,
                activeText: '✓ Lafzatullah Vurgusu: Açık',
                inactiveText: 'Lafzatullah Vurgusu: Kapalı',
                theme: theme,
                onPressed: onToggleDivine,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ModalToggleChip(
                active: isComparing,
                activeText: '✓ Meâl Karşılaştırma: Açık',
                inactiveText: 'Meâl Karşılaştırma: Kapalı',
                theme: theme,
                onPressed: onToggleCompare,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModalToggleChip(
                active: showTranslit,
                activeText: '✓ Türkçe Okunuş: Açık',
                inactiveText: 'Türkçe Okunuş: Kapalı',
                theme: theme,
                onPressed: onToggleTranslit,
              ),
            ),
          ],
        ),
        if (!isTv && onOpenTafseerLibrary != null) ...[
          const SizedBox(height: 10),
          ListTile(
            tileColor: theme.cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Icon(Icons.auto_stories_rounded, color: theme.accentColor),
            title: Text(
              'Varsayılan Meâl: ${activeMealInfo.title}',
              style: TextStyle(fontFamily: 'Outfit', fontSize: 13.5, fontWeight: FontWeight.w700, color: theme.textColor),
            ),
            subtitle: Text(
              'Değiştirmek veya tefsir indirmek için dokunun',
              style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: theme.subColor),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: theme.subColor),
            onTap: onOpenTafseerLibrary,
          ),
        ],
      ],
    );
  }
}

class _ModalToggleChip extends StatelessWidget {
  final bool active;
  final String activeText;
  final String inactiveText;
  final QuranReadingModalTheme theme;
  final VoidCallback onPressed;

  const _ModalToggleChip({
    required this.active,
    required this.activeText,
    required this.inactiveText,
    required this.theme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 14,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? theme.accentColor : theme.cardBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          active ? activeText : inactiveText,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: active ? theme.selectedTextColor : theme.textColor,
          ),
        ),
      ),
    );
  }
}
