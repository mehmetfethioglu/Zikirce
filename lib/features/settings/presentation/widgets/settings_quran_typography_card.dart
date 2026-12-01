import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../providers/settings_provider.dart';
import 'settings_ios_list_kit.dart';

/// Kur'an teması, hat seçimi, önizleme ve okuma/ezber modları kartı.
class SettingsQuranTypographyCard extends ConsumerWidget {
  const SettingsQuranTypographyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final settings = ref.watch(userSettingsProvider);
    final notifier = ref.read(userSettingsProvider.notifier);
    final activeFontFamily = ref.watch(quranFontFamilyProvider);
    final activeFontSize = ref.watch(quranFontSizeProvider);
    final activeLineHeight = ref.watch(quranLineHeightProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);

    return SettingsGroupedCard(
      padding: const EdgeInsets.all(16),
      children: [
        _QuranThemeDropdownRow(
          title: l10n.translate('Settings_QuranTheme'),
          subtitle: l10n.translate('Settings_QuranThemeDesc'),
          value: settings.selectedQuranTheme,
          items: [
            l10n.translate('Settings_ThemeClassicYellow'),
            l10n.translate('Settings_ThemeWhite'),
            l10n.translate('Settings_ThemeNight'),
            l10n.translate('Settings_ThemeSepia'),
          ],
          colors: colors,
          onChanged: (v) => v != null ? notifier.setSelectedQuranTheme(v) : null,
        ),
        const SizedBox(height: 14),
        _QuranThemeDropdownRow(
          title: l10n.translate('Settings_EzberTheme'),
          subtitle: l10n.translate('Settings_EzberThemeDesc'),
          value: settings.selectedEzberTheme,
          items: [
            l10n.translate('Settings_ThemeWhite'),
            l10n.translate('Settings_ThemeClassicYellow'),
            l10n.translate('Settings_ThemeNight'),
          ],
          colors: colors,
          onChanged: (v) => v != null ? notifier.setSelectedEzberTheme(v) : null,
        ),
        const Divider(height: 24),
        _QuranBismillahPreviewBox(
          fontFamily: activeFontFamily,
          fontSize: activeFontSize,
          lineHeight: activeLineHeight,
          isBold: settings.isBoldArabic,
          highlightDivine: highlightDivine,
          label: l10n.translate('Settings_Preview'),
          primaryText: colors.primaryText,
        ),
        const SizedBox(height: 16),
        _QuranFontSelectorRow(
          activeFontFamily: activeFontFamily,
          label: l10n.translate('Settings_FontFamily'),
          colors: colors,
          onSelectFont: (f) => ref.read(quranFontFamilyProvider.notifier).setFont(f),
        ),
        const SizedBox(height: 14),
        _QuranTypographySliders(
          fontSize: activeFontSize,
          lineHeight: activeLineHeight,
          colors: colors,
          l10n: l10n,
          onFontSizeChanged: (v) => ref.read(quranFontSizeProvider.notifier).setFontSize(v),
          onLineHeightChanged: (v) => ref.read(quranLineHeightProvider.notifier).setLineHeight(v),
        ),
        SettingsSwitchTile(title: l10n.translate('Settings_BoldArabic'), value: settings.isBoldArabic, onChanged: notifier.toggleBoldArabic),
        SettingsSwitchTile(title: l10n.translate('Settings_DivineWords'), subtitle: l10n.translate('Settings_DivineWordsDesc'), value: highlightDivine, onChanged: (v) => ref.read(highlightDivineWordsProvider.notifier).setEnabled(v)),
        SettingsSwitchTile(title: l10n.translate('Settings_MaskingMode'), value: settings.isMaskingMode, onChanged: notifier.toggleMaskingMode),
        SettingsSwitchTile(title: l10n.translate('Settings_BlurMode'), value: settings.isBlurMode, onChanged: notifier.toggleBlurMode),
        SettingsSwitchTile(
          title: l10n.isTurkish ? 'Dinlemeye Besmele ile Başla' : 'Start Recitation with Bismillah',
          subtitle: l10n.isTurkish ? 'Mukabele ve kelime takipli dinlemede tilavete başlarken Besmele-i Şerif okur' : 'Recites Bismillah before recitation in mukabele and talim modes',
          value: settings.isPlayBesmeleOnStartEnabled,
          onChanged: notifier.togglePlayBesmeleOnStart,
        ),
      ],
    );
  }
}

class _QuranThemeDropdownRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final List<String> items;
  final AppThemeColors colors;
  final ValueChanged<String?> onChanged;

  const _QuranThemeDropdownRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.colors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.first;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colors.primaryText)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.borderStroke),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: safeValue,
              dropdownColor: colors.cardBackgroundAlt,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.primaryText),
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuranBismillahPreviewBox extends StatelessWidget {
  final String fontFamily;
  final double fontSize;
  final double lineHeight;
  final bool isBold;
  final bool highlightDivine;
  final String label;
  final Color primaryText;

  const _QuranBismillahPreviewBox({
    required this.fontFamily,
    required this.fontSize,
    required this.lineHeight,
    required this.isBold,
    required this.highlightDivine,
    required this.label,
    required this.primaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: primaryText)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F4EC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2DDD2)),
          ),
          alignment: Alignment.center,
          child: Text.rich(
            TextSpan(
              children: [
                ...QuranWordHighlighter.buildHighlightedSpans(
                  rawText: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحٖيمِ',
                  baseStyle: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fontSize.clamp(16.0, 44.0),
                    fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                    color: const Color(0xFF1B1917),
                    height: lineHeight,
                  ),
                  isDark: false,
                  enabled: highlightDivine,
                ),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ZikirceAyahStopMarker(
                      number: '١',
                      isDark: false,
                      isHighlight: false,
                      fontFamily: fontFamily,
                      size: 26,
                    ),
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
        ),
      ],
    );
  }
}

class _QuranFontSelectorRow extends StatelessWidget {
  final String activeFontFamily;
  final String label;
  final AppThemeColors colors;
  final ValueChanged<String> onSelectFont;

  const _QuranFontSelectorRow({
    required this.activeFontFamily,
    required this.label,
    required this.colors,
    required this.onSelectFont,
  });

  @override
  Widget build(BuildContext context) {
    const fonts = [
      (title: 'Amasya Abay', code: 'AmasyaAbay'),
      (title: 'mushaf', code: 'mushaf'),
      (title: 'mushaf_bold', code: 'mushaf_bold'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (int i = 0; i < fonts.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelectFont(fonts[i].code),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                    decoration: BoxDecoration(
                      color: activeFontFamily == fonts[i].code ? colors.accent.withValues(alpha: 0.14) : colors.cardBackgroundAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: activeFontFamily == fonts[i].code ? colors.accent : colors.borderStroke,
                        width: activeFontFamily == fonts[i].code ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text('بِسْمِ', style: TextStyle(fontFamily: fonts[i].code, fontSize: 18, color: colors.primaryText)),
                        const SizedBox(height: 4),
                        Text(fonts[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: activeFontFamily == fonts[i].code ? colors.accent : colors.secondaryTextAlt)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _QuranTypographySliders extends StatelessWidget {
  final double fontSize;
  final double lineHeight;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<double> onLineHeightChanged;

  const _QuranTypographySliders({
    required this.fontSize,
    required this.lineHeight,
    required this.colors,
    required this.l10n,
    required this.onFontSizeChanged,
    required this.onLineHeightChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.translate('Settings_FontSize'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
            Text('${fontSize.toInt()} pt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.accent)),
          ],
        ),
        Slider(value: fontSize.clamp(16.0, 72.0), min: 16, max: 72, activeColor: colors.accent, onChanged: onFontSizeChanged),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.translate('Settings_LineSpacing'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.primaryText)),
            Text('${lineHeight.toStringAsFixed(1)}x', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: colors.accent)),
          ],
        ),
        Slider(value: lineHeight.clamp(1.4, 3.2), min: 1.4, max: 3.2, divisions: 18, activeColor: colors.accent, onChanged: onLineHeightChanged),
      ],
    );
  }
}
