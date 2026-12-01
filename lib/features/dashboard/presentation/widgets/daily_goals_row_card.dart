import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Günlük hedefler alt penceresi üst tutamaç ve ilerleme sayacı başlığı.
class DailyGoalsSheetHeader extends StatelessWidget {
  final int completedCount;
  final int totalCount;
  final bool isGold;

  const DailyGoalsSheetHeader({
    super.key,
    required this.completedCount,
    required this.totalCount,
    required this.isGold,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colors.borderStroke,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.isTurkish
                        ? '🌟 Altın Gün Hedefleri'
                        : '🌟 Golden Day Goals',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.isTurkish
                        ? 'Her hedef için manevi paylaşım kartı oluşturabilir, tüm hedeflerle sandığı açabilirsiniz!'
                        : 'Share a spiritual card for any goal and complete all goals to unlock the chest!',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isGold
                    ? const Color(0xFFFEF08A)
                    : colors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isGold
                      ? const Color(0xFFEAB308)
                      : colors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '$completedCount/$totalCount',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: isGold ? const Color(0xFF854D0E) : colors.accent,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tekil ibadet hedefi satırı (etiketler, paylaş butonu, tamamlandı işareti).
class DailyGoalRowCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final bool isDone;
  final bool isMandatory;
  final bool isExcused;
  final VoidCallback onShareTap;

  const DailyGoalRowCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDone,
    this.isMandatory = false,
    this.isExcused = false,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          decoration: isDone && !isExcused
                              ? TextDecoration.lineThrough
                              : null,
                          color: isDone
                              ? colors.secondaryTextAlt
                              : colors.primaryText,
                        ),
                      ),
                    ),
                    if (isMandatory)
                      const _GoalStatusBadge(
                        label: 'Zorunlu',
                        color: Color(0xFF2E7D32),
                      ),
                    if (isExcused)
                      const _GoalStatusBadge(
                        label: 'Muaf 🌸',
                        color: Color(0xFFE91E63),
                      ),
                  ],
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.secondaryTextAlt,
                  ),
                ),
              ],
            ),
          ),
          _GoalRowShareButton(isDone: isDone, onTap: onShareTap),
          Icon(
            isDone
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isDone ? const Color(0xFF10B981) : colors.borderStroke,
            size: 22,
          ),
        ],
      ),
    );
  }
}

class _GoalStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _GoalStatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _GoalRowShareButton extends StatelessWidget {
  final bool isDone;
  final VoidCallback onTap;

  const _GoalRowShareButton({required this.isDone, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isDone
              ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
              : colors.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDone
                ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                : colors.accent.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.share_rounded,
              size: 13,
              color: isDone ? const Color(0xFFD97706) : colors.accent,
            ),
            const SizedBox(width: 4),
            Text(
              'Paylaş',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: isDone ? const Color(0xFFD97706) : colors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
