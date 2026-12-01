import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/tv_focusable.dart';

/// Kur'an okuma ayarları modalının ortak tema renk paleti.
class QuranReadingModalTheme {
  final bool isDark;
  final Color bgColor;
  final Color cardBg;
  final Color textColor;
  final Color subColor;
  final Color accentColor;
  final Color goldBorder;

  const QuranReadingModalTheme({
    required this.isDark,
    required this.bgColor,
    required this.cardBg,
    required this.textColor,
    required this.subColor,
    required this.accentColor,
    required this.goldBorder,
  });

  factory QuranReadingModalTheme.of(bool isDark) {
    return QuranReadingModalTheme(
      isDark: isDark,
      bgColor: isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF7),
      cardBg: isDark ? const Color(0xFF1E242C) : const Color(0xFFF5EFE2),
      textColor: isDark ? Colors.white : const Color(0xFF1E2B27),
      subColor: isDark ? const Color(0xFF9EA6B2) : const Color(0xFF6B5848),
      accentColor: isDark ? AppColors.gold400 : const Color(0xFF1E6F5C),
      goldBorder: isDark ? const Color(0xFFC5A358) : const Color(0xFFA67C2E),
    );
  }

  Color get selectedTextColor => isDark ? Colors.black : Colors.white;
  Color get selectedSubTextColor => isDark ? Colors.black87 : Colors.white70;
}

/// Hızlı Arapça hat boyutu şablonları + ince ayar kontrolü.
class QuranReadingArabicFontSizeSection extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final double arSize;
  final bool isTv;
  final ValueChanged<double> onSetArabicSize;

  const QuranReadingArabicFontSizeSection({
    super.key,
    required this.theme,
    required this.arSize,
    required this.isTv,
    required this.onSetArabicSize,
  });

  static const _presets = <({String label, double size, String subtitle})>[
    (label: 'Tam Ekran', size: 34.0, subtitle: '34 pt • Dengeli'),
    (label: 'Büyük Hat', size: 40.0, subtitle: '40 pt • Rahat'),
    (label: 'Çok Büyük', size: 48.0, subtitle: '48 pt • Geniş'),
    (label: 'Dev TV', size: 56.0, subtitle: '56 pt • Uzak Mesafe'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hızlı Hat Boyutu Seçimi',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.subColor),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < _presets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _FontChoiceTile(
                  autofocus: i == 0,
                  title: _presets[i].label,
                  subtitle: _presets[i].subtitle,
                  selected: (arSize - _presets[i].size).abs() < 1.5,
                  theme: theme,
                  onPressed: () => onSetArabicSize(_presets[i].size),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: theme.cardBg, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Arapça Hat Boyutu: ${arSize.toInt()} pt',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.textColor),
                    ),
                  ),
                  _ModalStepButton(
                    label: '− Küçült',
                    isPrimary: false,
                    theme: theme,
                    onPressed: () => onSetArabicSize(arSize - 2.0),
                  ),
                  const SizedBox(width: 8),
                  _ModalStepButton(
                    label: '+ Büyüt',
                    isPrimary: true,
                    theme: theme,
                    onPressed: () => onSetArabicSize(arSize + 2.0),
                  ),
                ],
              ),
              if (!isTv)
                Slider(
                  value: arSize.clamp(20.0, 64.0),
                  min: 20.0,
                  max: 64.0,
                  activeColor: theme.accentColor,
                  onChanged: onSetArabicSize,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Arapça kaligrafi yazı tipi seçimi (`AmasyaAbay`, `mushaf`, `mushaf_bold`).
class QuranReadingFontFamilySection extends StatelessWidget {
  final QuranReadingModalTheme theme;
  final String fontFamily;
  final ValueChanged<String> onSelectFont;

  const QuranReadingFontFamilySection({
    super.key,
    required this.theme,
    required this.fontFamily,
    required this.onSelectFont,
  });

  static const _fontFamilies = <({String id, String title, String subtitle})>[
    (id: 'AmasyaAbay', title: 'Amasya Abay', subtitle: 'Diyanet Nesih Hattı'),
    (id: 'mushaf', title: 'Klasik Mushaf', subtitle: 'Medine Mushaf Hattı'),
    (id: 'mushaf_bold', title: 'Kalın Mushaf', subtitle: 'TV İçin Tok Hat'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Arapça Hat Yazı Tipi (Kaligrafi)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.subColor),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < _fontFamilies.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _FontChoiceTile(
                  autofocus: false,
                  title: _fontFamilies[i].title,
                  subtitle: _fontFamilies[i].subtitle,
                  selected: fontFamily == _fontFamilies[i].id,
                  theme: theme,
                  onPressed: () => onSelectFont(_fontFamilies[i].id),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _FontChoiceTile extends StatelessWidget {
  final bool autofocus;
  final String title;
  final String subtitle;
  final bool selected;
  final QuranReadingModalTheme theme;
  final VoidCallback onPressed;

  const _FontChoiceTile({
    required this.autofocus,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.theme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      borderRadius: 14,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? theme.accentColor : theme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? theme.goldBorder : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: selected ? theme.selectedTextColor : theme.textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected ? theme.selectedSubTextColor : theme.subColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModalStepButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final QuranReadingModalTheme theme;
  final VoidCallback onPressed;

  const _ModalStepButton({
    required this.label,
    required this.isPrimary,
    required this.theme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: 10,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isPrimary ? theme.accentColor : theme.bgColor,
          borderRadius: BorderRadius.circular(10),
          border: isPrimary
              ? null
              : Border.all(color: theme.goldBorder.withValues(alpha: 0.45)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isPrimary ? FontWeight.w900 : FontWeight.w800,
            color: isPrimary ? theme.selectedTextColor : theme.textColor,
          ),
        ),
      ),
    );
  }
}
