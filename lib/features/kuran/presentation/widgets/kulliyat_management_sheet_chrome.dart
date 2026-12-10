import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KulliyatSheetHeader extends StatelessWidget {
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final VoidCallback onReset;

  const KulliyatSheetHeader({
    super.key,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            color: subColor.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
          child: Row(
            children: [
              Icon(Icons.auto_stories_rounded, color: goldColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Külliyat Düzeni & Okuma Stüdyosu',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Kitap ekle, raf sırası, cilt ve okuma ayarları',
                      style: TextStyle(color: subColor, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('Sıfırla', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: goldColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class KulliyatSectionTabBar extends StatelessWidget {
  final int section;
  final bool isDark;
  final Color textColor;
  final Color goldColor;
  final ValueChanged<int> onSelectSection;

  const KulliyatSectionTabBar({
    super.key,
    required this.section,
    required this.isDark,
    required this.textColor,
    required this.goldColor,
    required this.onSelectSection,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0E1117) : const Color(0xFFEEE6D5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            _KulliyatTabSegment(
              label: 'Kitaplık & Ekle',
              selected: section == 0,
              goldColor: goldColor,
              textColor: textColor,
              onTap: () => onSelectSection(0),
            ),
            _KulliyatTabSegment(
              label: 'Kapak & Ebat',
              selected: section == 1,
              goldColor: goldColor,
              textColor: textColor,
              onTap: () => onSelectSection(1),
            ),
            _KulliyatTabSegment(
              label: 'Okuma Ayarları',
              selected: section == 2,
              goldColor: goldColor,
              textColor: textColor,
              onTap: () => onSelectSection(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _KulliyatTabSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final Color goldColor;
  final Color textColor;
  final VoidCallback onTap;

  const _KulliyatTabSegment({
    required this.label,
    required this.selected,
    required this.goldColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? goldColor.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: selected
                ? Border.all(color: goldColor.withValues(alpha: 0.55))
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? goldColor : textColor.withValues(alpha: 0.72),
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
