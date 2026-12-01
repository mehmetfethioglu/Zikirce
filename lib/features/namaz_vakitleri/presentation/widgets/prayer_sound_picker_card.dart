import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Namaz vakitleri bildirim sesi seçim ve önizleme kartı.
class PrayerSoundPickerCard extends StatelessWidget {
  final String selectedSound;
  final ValueChanged<String> onSelectSound;
  final AppThemeColors colors;
  final bool isTr;

  const PrayerSoundPickerCard({
    super.key,
    required this.selectedSound,
    required this.onSelectSound,
    required this.colors,
    required this.isTr,
  });

  static const List<({String raw, String labelTr, String labelEn, String previewKey})>
      _soundOptions = [
    (raw: 'Ezan Sesi', labelTr: '🕌 Ezan Sesi', labelEn: '🕌 Adhan Sound', previewKey: 'ezan'),
    (raw: 'Salâ Sesi', labelTr: '🕋 Salâ Sesi', labelEn: '🕋 Sala Sound', previewKey: 'sela'),
    (raw: 'Feraciye Duası', labelTr: '🤲 Feraciye Duası', labelEn: '🤲 Feraciye Prayer', previewKey: 'feraciye'),
    (raw: 'Kumru Sesi', labelTr: '🕊️ Kumru Sesi', labelEn: '🕊️ Dove Sound', previewKey: 'kumru'),
    (raw: 'Bülbül Sesi', labelTr: '🐦 Bülbül Sesi', labelEn: '🐦 Nightingale Sound', previewKey: 'bulbul'),
    (raw: 'Varsayılan (Tıklama Sesi)', labelTr: '🔔 Standart', labelEn: '🔔 Default', previewKey: 'default'),
    (raw: 'Sessiz', labelTr: '🔕 Sessiz', labelEn: '🔕 Silent', previewKey: 'none'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🔊', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isTr
                      ? 'Namaz vakitlerinde çalacak bildirim sesini seçin ve dinleyin'
                      : 'Choose and preview prayer notification sound',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.secondaryTextAlt,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<String?>(
            valueListenable: SoundPoolService.activePreviewSound,
            builder: (context, activePreview, _) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _soundOptions.map((opt) {
                  return _SoundOptionChip(
                    label: isTr ? opt.labelTr : opt.labelEn,
                    raw: opt.raw,
                    previewKey: opt.previewKey,
                    isSelected: selectedSound == opt.raw,
                    isPlaying: activePreview == opt.previewKey,
                    colors: colors,
                    onSelect: onSelectSound,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SoundOptionChip extends StatelessWidget {
  final String label;
  final String raw;
  final String previewKey;
  final bool isSelected;
  final bool isPlaying;
  final AppThemeColors colors;
  final ValueChanged<String> onSelect;

  const _SoundOptionChip({
    required this.label,
    required this.raw,
    required this.previewKey,
    required this.isSelected,
    required this.isPlaying,
    required this.colors,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final hasLongPreview =
        previewKey == 'ezan' || previewKey == 'sela' || previewKey == 'feraciye';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticService.selectionClick();
        onSelect(raw);
        if (hasLongPreview) {
          SoundPoolService.togglePreviewSound(previewKey);
        } else {
          SoundPoolService.playSoundByName(raw);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accent.withValues(alpha: 0.16)
              : colors.pageBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.accent : colors.borderStroke,
            width: isSelected ? 1.5 : 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? colors.accent : colors.primaryText,
              ),
            ),
            if (hasLongPreview) ...[
              const SizedBox(width: 6),
              Icon(
                isPlaying
                    ? Icons.stop_circle_rounded
                    : Icons.play_circle_fill_rounded,
                size: 16,
                color: isPlaying ? Colors.orangeAccent : colors.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
