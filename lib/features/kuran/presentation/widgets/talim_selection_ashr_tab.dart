import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../providers/kuran_providers.dart';
import 'talim_ashr_presets.dart';
import 'talim_custom_ashr_card.dart';

/// Ashr-i Sherif selection tab: custom ayah range stepper + famous presets.
class TalimSelectionAshrTab extends ConsumerWidget {
  final int selectedSurahId;
  final int startAyah;
  final int endAyah;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onOpenSurahPicker;
  final ValueChanged<int> onStartAyahChanged;
  final ValueChanged<int> onEndAyahChanged;
  final void Function({
    required int surahId,
    required int startAyah,
    required int endAyah,
    required String title,
  }) onSubmitAshr;

  const TalimSelectionAshrTab({
    super.key,
    required this.selectedSurahId,
    required this.startAyah,
    required this.endAyah,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onOpenSurahPicker,
    required this.onStartAyahChanged,
    required this.onEndAyahChanged,
    required this.onSubmitAshr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final currentSurah =
        SurahDataProvider.getSurahById(selectedSurahId) ?? SurahDataProvider.surahs.first;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: [
        CustomAshrRangeCard(
          currentSurah: currentSurah,
          startAyah: startAyah,
          endAyah: endAyah,
          arabicFont: arabicFont,
          modeColor: modeColor,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          onOpenSurahPicker: onOpenSurahPicker,
          onStartAyahChanged: onStartAyahChanged,
          onEndAyahChanged: onEndAyahChanged,
          onSubmit: () => onSubmitAshr(
            surahId: currentSurah.id,
            startAyah: startAyah,
            endAyah: endAyah,
            title: '${currentSurah.name} Sûresi ($startAyah-$endAyah. Âyetler)',
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Meşhur Aşr-ı Şerifler', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: primaryTextColor)),
            Text('Tek tıkla dinle', style: TextStyle(fontSize: 11, color: secondaryTextColor)),
          ],
        ),
        const SizedBox(height: 10),
        for (final ashr in kFamousAshrPresets)
          _FamousAshrCard(
            ashr: ashr,
            arabicFont: arabicFont,
            modeColor: modeColor,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            onTap: () => onSubmitAshr(
              surahId: ashr.surahId,
              startAyah: ashr.startAyah,
              endAyah: ashr.endAyah,
              title: '${ashr.title} • ${ashr.subtitle}',
            ),
          ),
      ],
    );
  }
}

class _FamousAshrCard extends StatelessWidget {
  final AshrPreset ashr;
  final String arabicFont;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _FamousAshrCard({
    required this.ashr,
    required this.arabicFont,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderStroke)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: modeColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: Text(ashr.icon, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(ashr.title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: primaryTextColor)),
                          const Spacer(),
                          QuranStyleArabicText(
                            text: ashr.arabicTitle,
                            fontFamilyOverride: arabicFont,
                            fontSize: 15,
                            height: 1.5,
                            boldOverride: true,
                            highlightDivineOverride: false,
                            color: modeColor,
                            textAlign: TextAlign.right,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(ashr.subtitle, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: modeColor)),
                      const SizedBox(height: 2),
                      Text(ashr.benefit, style: TextStyle(fontSize: 10.5, color: secondaryTextColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.play_circle_fill_rounded, color: modeColor, size: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
