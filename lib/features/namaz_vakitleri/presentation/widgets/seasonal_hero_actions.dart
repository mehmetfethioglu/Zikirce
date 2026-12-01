import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../domain/models/religious_calendar_models.dart';
import 'religious_day_detail_sheet.dart';

/// Mevsimsel hero kartı alt aksiyon butonları (Rehber / Paylaş / İmsakiye / Oruç).
class SeasonalHeroActions extends StatelessWidget {
  final bool isRamadan;
  final bool isTr;
  final Color badgeColor;
  final ReligiousDayEntry nextDay;
  final VoidCallback? onOpenImsakiye;
  final VoidCallback? onJumpToRamadanTab;

  const SeasonalHeroActions({
    super.key,
    required this.isRamadan,
    required this.isTr,
    required this.badgeColor,
    required this.nextDay,
    this.onOpenImsakiye,
    this.onJumpToRamadanTab,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (isRamadan) ...[
          _HeroActionChip(
            icon: Icons.calendar_month_rounded,
            label: isTr ? '30 Günlük İmsakiye' : 'Ramadan Timetable',
            accent: badgeColor,
            filled: true,
            onTap: () {
              HapticService.selectionClick();
              onOpenImsakiye?.call();
            },
          ),
          _HeroActionChip(
            icon: Icons.check_circle_outline_rounded,
            label: isTr ? 'Oruç & Teravih' : 'Fasting Log',
            accent: badgeColor,
            filled: false,
            onTap: () {
              HapticService.selectionClick();
              onJumpToRamadanTab?.call();
            },
          ),
        ] else ...[
          _HeroActionChip(
            icon: Icons.menu_book_rounded,
            label: isTr ? 'İbadet Rehberi' : 'Worship Guide',
            accent: badgeColor,
            filled: true,
            onTap: () {
              HapticService.selectionClick();
              ReligiousDayDetailSheet.show(context, entry: nextDay);
            },
          ),
          _HeroActionChip(
            icon: Icons.share_rounded,
            label: isTr ? 'Tebrik Paylaş' : 'Share Greeting',
            accent: badgeColor,
            filled: false,
            onTap: () {
              HapticService.selectionClick();
              ZikirSharePreviewModal.show(
                context: context,
                zikirName: nextDay.greeting(isTr),
                arabicText: nextDay.arabicDua,
                virtue: nextDay.virtue(isTr),
                customSource: nextDay.hijriLabel(isTr),
                category: nextDay.title(isTr),
                initialTheme: ZikirShareThemeData.themeForGoalOrTask(
                  category: nextDay.title(isTr),
                ),
                initialShowCounterStats: false,
              );
            },
          ),
        ],
      ],
    );
  }
}

class _HeroActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool filled;
  final VoidCallback onTap;

  const _HeroActionChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: filled ? accent : colors.pageBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: filled ? accent : colors.borderStroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: filled ? Colors.white : colors.primaryText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: filled ? Colors.white : colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
