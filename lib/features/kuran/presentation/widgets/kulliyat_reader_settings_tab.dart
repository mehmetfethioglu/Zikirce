import 'package:flutter/material.dart';
import '../../data/islamic_bookshelf_models.dart';
import 'kulliyat_reader_theme_selector.dart';

class KulliyatReaderSettingsTab extends StatelessWidget {
  final IslamicBookReaderSettings settings;
  final IslamicBookReaderSettingsNotifier notifier;
  final ScrollController scrollController;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;

  const KulliyatReaderSettingsTab({
    super.key,
    required this.settings,
    required this.notifier,
    required this.scrollController,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        ReaderThemeSelector(
          settings: settings,
          notifier: notifier,
          cardColor: cardColor,
          textColor: textColor,
          goldColor: goldColor,
        ),
        const SizedBox(height: 12),
        _ReaderTypographyControlsCard(
          settings: settings,
          notifier: notifier,
          cardColor: cardColor,
          textColor: textColor,
          subColor: subColor,
          goldColor: goldColor,
        ),
      ],
    );
  }
}

class _ReaderTypographyControlsCard extends StatelessWidget {
  final IslamicBookReaderSettings settings;
  final IslamicBookReaderSettingsNotifier notifier;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;

  const _ReaderTypographyControlsCard({
    required this.settings,
    required this.notifier,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: goldColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReaderFontFamilyWrap(
            selectedFont: settings.fontFamily,
            textColor: textColor,
            goldColor: goldColor,
            onSelectFont: (font) =>
                notifier.updateSettings(settings.copyWith(fontFamily: font)),
          ),
          const SizedBox(height: 12),
          _FontSizeSliderRow(
            label: 'Türkçe Yazı Boyutu: ${settings.turkishFontSize.toInt()} px',
            value: settings.turkishFontSize,
            min: 14,
            max: 26,
            textColor: textColor,
            goldColor: goldColor,
            onChanged: (v) =>
                notifier.updateSettings(settings.copyWith(turkishFontSize: v)),
          ),
          _FontSizeSliderRow(
            label: 'Arapça Metin Boyutu: ${settings.arabicFontSize.toInt()} px',
            value: settings.arabicFontSize,
            min: 18,
            max: 36,
            textColor: textColor,
            goldColor: goldColor,
            onChanged: (v) =>
                notifier.updateSettings(settings.copyWith(arabicFontSize: v)),
          ),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: goldColor,
            title: Text(
              'Akıcı Kitap Modu (Kesintisiz Sahife)',
              style: TextStyle(color: textColor, fontSize: 13),
            ),
            subtitle: Text(
              'Madde ve parça kartları yerine tek sütun kitap akışı',
              style: TextStyle(color: subColor, fontSize: 11),
            ),
            value: settings.isFlowingBookLayout,
            onChanged: (v) => notifier.updateSettings(
              settings.copyWith(isFlowingBookLayout: v),
            ),
          ),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: goldColor,
            title: Text(
              'Orijinal Arapça Metni Göster',
              style: TextStyle(color: textColor, fontSize: 13),
            ),
            value: settings.showArabicText,
            onChanged: (v) =>
                notifier.updateSettings(settings.copyWith(showArabicText: v)),
          ),
          SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: goldColor,
            title: Text(
              'Osmanlıca / Lugat Kelime İpuçları',
              style: TextStyle(color: textColor, fontSize: 13),
            ),
            value: settings.showLugatWords,
            onChanged: (v) =>
                notifier.updateSettings(settings.copyWith(showLugatWords: v)),
          ),
        ],
      ),
    );
  }
}

class _ReaderFontFamilyWrap extends StatelessWidget {
  final String selectedFont;
  final Color textColor;
  final Color goldColor;
  final ValueChanged<String> onSelectFont;

  static const _fonts = <String>[
    'Merriweather',
    'Lora',
    'Crimson Pro',
    'Plus Jakarta Sans',
  ];

  const _ReaderFontFamilyWrap({
    required this.selectedFont,
    required this.textColor,
    required this.goldColor,
    required this.onSelectFont,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipografi / Yazı Karakteri',
          style: TextStyle(
            color: textColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _fonts.map((font) {
            final selected = selectedFont == font;
            return ChoiceChip(
              label: Text(font),
              selected: selected,
              selectedColor: goldColor.withValues(alpha: 0.22),
              labelStyle: TextStyle(
                color: selected ? goldColor : textColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) => onSelectFont(font),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _FontSizeSliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final Color textColor;
  final Color goldColor;
  final ValueChanged<double> onChanged;

  const _FontSizeSliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.textColor,
    required this.goldColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: (max - min).round(),
          activeColor: goldColor,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
