import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Custom Surah & Ayah start/end stepper card for Ashr selection tab.
class CustomAshrRangeCard extends StatelessWidget {
  final SureItem currentSurah;
  final int startAyah;
  final int endAyah;
  final String arabicFont;
  final Color modeColor;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onOpenSurahPicker;
  final ValueChanged<int> onStartAyahChanged;
  final ValueChanged<int> onEndAyahChanged;
  final VoidCallback onSubmit;

  const CustomAshrRangeCard({
    super.key,
    required this.currentSurah,
    required this.startAyah,
    required this.endAyah,
    required this.arabicFont,
    required this.modeColor,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onOpenSurahPicker,
    required this.onStartAyahChanged,
    required this.onEndAyahChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final totalAyahs = currentSurah.ayetSayisi;
    final selectedCount = (endAyah - startAyah + 1).clamp(1, totalAyahs);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: borderStroke)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Özel Âyet Aralığı Belirle', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: primaryTextColor)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: modeColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: Text('$selectedCount Âyet', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: modeColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SurahPickerSelectorRow(
            currentSurah: currentSurah,
            arabicFont: arabicFont,
            modeColor: modeColor,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            onTap: onOpenSurahPicker,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _AyahStepperBox(
                  label: 'Başlangıç Âyeti',
                  value: startAyah,
                  canDecrement: startAyah > 1,
                  canIncrement: startAyah < endAyah,
                  modeColor: modeColor,
                  borderStroke: borderStroke,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  onDecrement: () => onStartAyahChanged(startAyah - 1),
                  onIncrement: () => onStartAyahChanged(startAyah + 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AyahStepperBox(
                  label: 'Bitiş Âyeti',
                  value: endAyah,
                  canDecrement: endAyah > startAyah,
                  canIncrement: endAyah < totalAyahs,
                  modeColor: modeColor,
                  borderStroke: borderStroke,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  onDecrement: () => onEndAyahChanged(endAyah - 1),
                  onIncrement: () => onEndAyahChanged(endAyah + 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: modeColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
            ),
            onPressed: onSubmit,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${currentSurah.name} ($startAyah-$endAyah) Başla', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                const SizedBox(width: 6),
                const Icon(Icons.play_arrow_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SurahPickerSelectorRow extends StatelessWidget {
  final SureItem currentSurah;
  final String arabicFont;
  final Color modeColor;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _SurahPickerSelectorRow({
    required this.currentSurah,
    required this.arabicFont,
    required this.modeColor,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(14), border: Border.all(color: borderStroke)),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: modeColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              alignment: Alignment.center,
              child: Text('${currentSurah.id}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: modeColor)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${currentSurah.name} Sûresi', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: primaryTextColor)),
                  Text('${currentSurah.ayetSayisi} Âyet • ${currentSurah.type}', style: TextStyle(fontSize: 11, color: secondaryTextColor)),
                ],
              ),
            ),
            QuranStyleArabicText(
              text: currentSurah.nameArabic,
              fontFamilyOverride: arabicFont,
              fontSize: 17,
              height: 1.5,
              boldOverride: true,
              highlightDivineOverride: false,
              color: primaryTextColor,
              textAlign: TextAlign.right,
            ),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down_rounded, color: secondaryTextColor, size: 20),
          ],
        ),
      ),
    );
  }
}

class _AyahStepperBox extends StatelessWidget {
  final String label;
  final int value;
  final bool canDecrement;
  final bool canIncrement;
  final Color modeColor;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _AyahStepperBox({
    required this.label,
    required this.value,
    required this.canDecrement,
    required this.canIncrement,
    required this.modeColor,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14), border: Border.all(color: borderStroke)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10.5, color: secondaryTextColor, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: canDecrement ? onDecrement : null,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.remove, size: 16, color: primaryTextColor),
                ),
              ),
              Text('$value', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: modeColor)),
              InkWell(
                onTap: canIncrement ? onIncrement : null,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.add, size: 16, color: primaryTextColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
