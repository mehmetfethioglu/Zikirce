import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zikirce/features/zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../../core/theme/app_colors.dart';

/// Hikâye (9:16) / Kare (1:1) format seçici çubuğu.
class QuickStatsFormatBar extends StatelessWidget {
  final ZikirShareCardFormat selectedFormat;
  final bool isDark;
  final ValueChanged<ZikirShareCardFormat> onFormatChanged;

  const QuickStatsFormatBar({
    super.key,
    required this.selectedFormat,
    required this.isDark,
    required this.onFormatChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A232E) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _QuickStatsFormatChip(
            title: 'Hikâye (9:16)',
            icon: Icons.stay_current_portrait_rounded,
            isSelected: selectedFormat == ZikirShareCardFormat.story9x16,
            isDark: isDark,
            onTap: () {
              HapticFeedback.selectionClick();
              onFormatChanged(ZikirShareCardFormat.story9x16);
            },
          ),
          const SizedBox(width: 8),
          _QuickStatsFormatChip(
            title: 'Kare (1:1)',
            icon: Icons.crop_square_rounded,
            isSelected: selectedFormat == ZikirShareCardFormat.square1x1,
            isDark: isDark,
            onTap: () {
              HapticFeedback.selectionClick();
              onFormatChanged(ZikirShareCardFormat.square1x1);
            },
          ),
        ],
      ),
    );
  }
}

class _QuickStatsFormatChip extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDark;

  const _QuickStatsFormatChip({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF2B3848) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.gold500.withValues(alpha: 0.6)
                : Colors.transparent,
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? AppColors.gold500
                  : (isDark ? Colors.white54 : Colors.black54),
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black)
                    : (isDark ? Colors.white60 : Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Özel gün tebrik bilgisi yatay seçici şeridi.
class QuickStatsGreetingPicker extends StatelessWidget {
  final String selectedMode;
  final bool isDark;
  final ValueChanged<String> onSelected;

  const QuickStatsGreetingPicker({
    super.key,
    required this.selectedMode,
    required this.isDark,
    required this.onSelected,
  });

  static const List<(String key, String label, String icon)> _greetings = [
    ('auto', 'Otomatik Tebrik', '🌟'),
    ('cuma', 'Hayırlı Cumalar', '🕌'),
    ('kandil', 'Kandil Tebriği', '✨'),
    ('ramazan', 'Ramazan', '🌙'),
    ('bayram', 'Bayram', '🎉'),
    ('none', 'Tebriksiz', '✖'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'ÖZEL GÜN TEBRİK BİLGİSİ',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white54 : Colors.black54,
              letterSpacing: 0.8,
            ),
          ),
        ),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _greetings.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final g = _greetings[index];
              final isSelected = selectedMode == g.$1;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(g.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.gold500.withValues(alpha: 0.22)
                        : (isDark
                            ? const Color(0xFF1F2937)
                            : const Color(0xFFE5E7EB)),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isSelected ? AppColors.gold500 : Colors.transparent,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(g.$3, style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        g.$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? AppColors.gold500
                              : (isDark ? Colors.white70 : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Kart tema paleti seçim satırı.
class QuickStatsThemeStrip extends StatelessWidget {
  final ZikirShareCardTheme selectedTheme;
  final bool isDark;
  final ValueChanged<ZikirShareCardTheme> onThemeChanged;

  const QuickStatsThemeStrip({
    super.key,
    required this.selectedTheme,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'TEMA SEÇİMİ',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white54 : Colors.black54,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Row(
          children: ZikirShareCardTheme.values.map((themeOption) {
            final themeData = ZikirShareThemeData.fromEnum(themeOption);
            final isSelected = selectedTheme == themeOption;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onThemeChanged(themeOption);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        themeData.gradientColors.first,
                        themeData.gradientColors.last,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? themeData.accentColor
                          : Colors.white12,
                      width: isSelected ? 2.5 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: themeData.accentColor
                                  .withValues(alpha: 0.35),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    themeData.nameTr.split(' ').first,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
