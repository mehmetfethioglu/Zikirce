import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import 'mushaf_page_widget.dart';

class MushafReadingModeBar extends StatelessWidget
    implements PreferredSizeWidget {
  final bool isDark;
  final bool isNarrowCoverScreen;
  final MushafReadingMode readingMode;
  final Color goldColor;
  final Color titleColor;
  final Color subtitleColor;
  final ValueChanged<MushafReadingMode> onSelectReadingMode;

  const MushafReadingModeBar({
    super.key,
    required this.isDark,
    required this.isNarrowCoverScreen,
    required this.readingMode,
    required this.goldColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onSelectReadingMode,
  });

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context) {
    final horizontalPad = isNarrowCoverScreen ? 10.0 : 16.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 8),
      child: Container(
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181C22) : const Color(0xFFF1EAE0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: goldColor.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            _ReadingModeChip(
              mode: MushafReadingMode.mushaf,
              label: 'Mushaf',
              icon: Icons.auto_stories_rounded,
              isSelected: readingMode == MushafReadingMode.mushaf,
              isDark: isDark,
              goldColor: goldColor,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              onSelect: onSelectReadingMode,
            ),
            _ReadingModeChip(
              mode: MushafReadingMode.ayatAndMeal,
              label: 'Âyet + Meâl',
              icon: Icons.view_headline_rounded,
              isSelected: readingMode == MushafReadingMode.ayatAndMeal,
              isDark: isDark,
              goldColor: goldColor,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              onSelect: onSelectReadingMode,
            ),
            _ReadingModeChip(
              mode: MushafReadingMode.mealOnly,
              label: 'Meâl',
              icon: Icons.subject_rounded,
              isSelected: readingMode == MushafReadingMode.mealOnly,
              isDark: isDark,
              goldColor: goldColor,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              onSelect: onSelectReadingMode,
            ),
            _ReadingModeChip(
              mode: MushafReadingMode.tafseer,
              label: 'Tefsir',
              icon: Icons.library_books_rounded,
              isSelected: readingMode == MushafReadingMode.tafseer,
              isDark: isDark,
              goldColor: goldColor,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              onSelect: onSelectReadingMode,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingModeChip extends StatelessWidget {
  final MushafReadingMode mode;
  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final Color goldColor;
  final Color titleColor;
  final Color subtitleColor;
  final ValueChanged<MushafReadingMode> onSelect;

  const _ReadingModeChip({
    required this.mode,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.goldColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticService.selectionClick();
          onSelect(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? const Color(0xFF28303B) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 13, color: isSelected ? goldColor : subtitleColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? titleColor : subtitleColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
