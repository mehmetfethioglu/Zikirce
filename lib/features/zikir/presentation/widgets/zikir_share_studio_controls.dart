import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/islamic_special_days_service.dart';
import '../../../../core/theme/app_colors.dart';
import 'zikir_share_card_widget.dart';
import 'zikir_share_studio_chips.dart';

class ShareFormatAndTogglesBar extends StatelessWidget {
  final ZikirShareCardFormat selectedFormat;
  final bool showArabicText;
  final bool showCounterStats;
  final bool isDark;
  final ValueChanged<ZikirShareCardFormat> onSelectFormat;
  final VoidCallback onToggleArabic;
  final VoidCallback onToggleCounter;

  const ShareFormatAndTogglesBar({
    super.key,
    required this.selectedFormat,
    required this.showArabicText,
    required this.showCounterStats,
    required this.isDark,
    required this.onSelectFormat,
    required this.onToggleArabic,
    required this.onToggleCounter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A232E) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ShareFormatChip(
                title: 'Hikâye (9:16)',
                icon: Icons.stay_current_portrait_rounded,
                isSelected: selectedFormat == ZikirShareCardFormat.story9x16,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelectFormat(ZikirShareCardFormat.story9x16);
                },
                isDark: isDark,
              ),
              const SizedBox(width: 4),
              ShareFormatChip(
                title: 'Kare (1:1)',
                icon: Icons.crop_square_rounded,
                isSelected: selectedFormat == ZikirShareCardFormat.square1x1,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelectFormat(ZikirShareCardFormat.square1x1);
                },
                isDark: isDark,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ShareCheckboxToggle(
                label: 'Arapça',
                checked: showArabicText,
                isDark: isDark,
                onTap: onToggleArabic,
              ),
              const SizedBox(width: 4),
              _ShareCheckboxToggle(
                label: 'Sayaç',
                checked: showCounterStats,
                isDark: isDark,
                onTap: onToggleCounter,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShareCheckboxToggle extends StatelessWidget {
  final String label;
  final bool checked;
  final bool isDark;
  final VoidCallback onTap;

  const _ShareCheckboxToggle({
    required this.label,
    required this.checked,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Icon(
              checked
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: checked
                  ? AppColors.gold500
                  : (isDark ? Colors.white38 : Colors.black38),
              size: 18,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShareTypographyAndPatternStrip extends StatelessWidget {
  final ZikirShareTypographyStyle selectedTypography;
  final ZikirSharePatternStyle selectedPattern;
  final bool isDark;
  final ValueChanged<ZikirShareTypographyStyle> onSelectTypography;
  final ValueChanged<ZikirSharePatternStyle> onSelectPattern;

  const ShareTypographyAndPatternStrip({
    super.key,
    required this.selectedTypography,
    required this.selectedPattern,
    required this.isDark,
    required this.onSelectTypography,
    required this.onSelectPattern,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          ShareSmallStudioChip(
            label: 'Modern Yazı',
            icon: Icons.text_format_rounded,
            isSelected:
                selectedTypography == ZikirShareTypographyStyle.modernOutfit,
            onTap: () =>
                onSelectTypography(ZikirShareTypographyStyle.modernOutfit),
            isDark: isDark,
          ),
          ShareSmallStudioChip(
            label: 'Klasik Kitap',
            icon: Icons.menu_book_rounded,
            isSelected:
                selectedTypography == ZikirShareTypographyStyle.classicAmiri,
            onTap: () =>
                onSelectTypography(ZikirShareTypographyStyle.classicAmiri),
            isDark: isDark,
          ),
          ShareSmallStudioChip(
            label: 'Kitabe',
            icon: Icons.account_balance_rounded,
            isSelected:
                selectedTypography == ZikirShareTypographyStyle.royalCinzel,
            onTap: () =>
                onSelectTypography(ZikirShareTypographyStyle.royalCinzel),
            isDark: isDark,
          ),
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: isDark ? Colors.white24 : Colors.black12,
          ),
          ShareSmallStudioChip(
            label: 'Mihrap & Sufi',
            icon: Icons.mosque_rounded,
            isSelected: selectedPattern == ZikirSharePatternStyle.mihrapSufi,
            onTap: () => onSelectPattern(ZikirSharePatternStyle.mihrapSufi),
            isDark: isDark,
          ),
          ShareSmallStudioChip(
            label: 'Selçuklu',
            icon: Icons.star_border_purple500_rounded,
            isSelected: selectedPattern == ZikirSharePatternStyle.seljukStar,
            onTap: () => onSelectPattern(ZikirSharePatternStyle.seljukStar),
            isDark: isDark,
          ),
          ShareSmallStudioChip(
            label: 'Yalın Nur',
            icon: Icons.blur_on_rounded,
            isSelected: selectedPattern == ZikirSharePatternStyle.minimalGlow,
            onTap: () => onSelectPattern(ZikirSharePatternStyle.minimalGlow),
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class ShareGreetingAndNoteStrip extends StatelessWidget {
  final bool isTurkish;
  final String? selectedGreeting;
  final int selectedNoteIndex;
  final int totalNotesCount;
  final ValueChanged<String?> onSelectGreeting;
  final VoidCallback onCycleNote;

  const ShareGreetingAndNoteStrip({
    super.key,
    required this.isTurkish,
    required this.selectedGreeting,
    required this.selectedNoteIndex,
    required this.totalNotesCount,
    required this.onSelectGreeting,
    required this.onCycleNote,
  });

  @override
  Widget build(BuildContext context) {
    final presets = IslamicSpecialDaysService.presetGreetings(
      isTurkish: isTurkish,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          ...presets.map((preset) {
            final isSelected = selectedGreeting == preset.greeting;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  preset.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                selected: isSelected,
                selectedColor: AppColors.gold500.withValues(alpha: 0.25),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onSelectGreeting(preset.greeting);
                },
                visualDensity: VisualDensity.compact,
              ),
            );
          }),
          ChoiceChip(
            label: Text(
              selectedNoteIndex == 0
                  ? '🤲 Dua Notu Ekle'
                  : '🤲 Dua Notu ($selectedNoteIndex/${totalNotesCount - 1})',
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    selectedNoteIndex > 0 ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            selected: selectedNoteIndex > 0,
            selectedColor: AppColors.gold500.withValues(alpha: 0.25),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onCycleNote();
            },
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
