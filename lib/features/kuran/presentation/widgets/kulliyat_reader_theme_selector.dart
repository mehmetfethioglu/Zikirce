import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/islamic_bookshelf_models.dart';

class ReaderThemeSelector extends StatelessWidget {
  final IslamicBookReaderSettings settings;
  final IslamicBookReaderSettingsNotifier notifier;
  final Color cardColor;
  final Color textColor;
  final Color goldColor;

  static const _themes = <(int, String, Color, Color)>[
    (0, 'Tahrir Parşömeni', Color(0xFFFBF3E2), Color(0xFF2B1E16)),
    (1, 'Klasik Sahife', Color(0xFFF8F9FA), Color(0xFF1E242B)),
    (2, 'Safir Gece', Color(0xFF0D1B2A), Color(0xFFE5ECF4)),
    (3, 'Zümrüt Huzur', Color(0xFF0C201B), Color(0xFFE6F2EE)),
    (4, 'Tam Siyah', Color(0xFF000000), Color(0xFFE8E6E3)),
  ];

  const ReaderThemeSelector({
    super.key,
    required this.settings,
    required this.notifier,
    required this.cardColor,
    required this.textColor,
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
          Text(
            'Okuma Teması (5 Özel Yüzey)',
            style: TextStyle(
              color: textColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _themes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final item = _themes[index];
                return _ReaderThemeTile(
                  label: item.$2,
                  bgColor: item.$3,
                  fgColor: item.$4,
                  selected: settings.themeIndex == item.$1,
                  goldColor: goldColor,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.updateSettings(
                      settings.copyWith(themeIndex: item.$1),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderThemeTile extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;
  final bool selected;
  final Color goldColor;
  final VoidCallback onTap;

  const _ReaderThemeTile({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.selected,
    required this.goldColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 108,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? goldColor : fgColor.withValues(alpha: 0.25),
            width: selected ? 2.2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aa',
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 15, color: goldColor),
              ],
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fgColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
