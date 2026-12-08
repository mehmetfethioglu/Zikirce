import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Mealbird-style Dislike / Undo / Like button bar beneath the swipe deck.
class RecipeTasteActionBar extends StatelessWidget {
  final bool hasActiveCard;
  final bool canUndo;
  final VoidCallback onDislike;
  final VoidCallback onUndo;
  final VoidCallback onLike;

  const RecipeTasteActionBar({
    super.key,
    required this.hasActiveCard,
    required this.canUndo,
    required this.onDislike,
    required this.onUndo,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CircleActionBtn(size: 56, icon: Icons.close_rounded, iconSize: 28, tooltip: 'Sevmedim', background: context.pastelBlushTint, foreground: context.accentDanger, onTap: hasActiveCard ? onDislike : null),
        const SizedBox(width: 18),
        _CircleActionBtn(size: 44, icon: Icons.undo_rounded, iconSize: 21, tooltip: 'Geri Al', background: context.subtleSurfaceColor, foreground: context.textSecondaryColor, onTap: canUndo ? onUndo : null),
        const SizedBox(width: 18),
        _CircleActionBtn(size: 56, icon: Icons.favorite_rounded, iconSize: 27, tooltip: 'Sevdim', background: context.pastelSageTint, foreground: context.accentPrimary, onTap: hasActiveCard ? onLike : null),
      ],
    );
  }
}

/// Compact borderless banner summarizing taste preferences and launching swipe mode.
class RecipeTasteStatusBanner extends StatelessWidget {
  final int likedCount;
  final int dislikedCount;
  final VoidCallback onOpenSwipe;
  final VoidCallback? onReset;

  const RecipeTasteStatusBanner({
    super.key,
    required this.likedCount,
    required this.dislikedCount,
    required this.onOpenSwipe,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasVotes = (likedCount + dislikedCount) > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BioMinimalUi.cardDecoration(context, radius: 16),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.pastelSageTint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.swipe_rounded, size: 18, color: context.accentPrimary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasVotes ? 'Damak tadı tercihin aktif' : 'Damak tadını öğret',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  hasVotes
                      ? '💚 $likedCount sevilen · 👎 $dislikedCount elenen'
                      : 'Sağa kaydır beğen, sola kaydır ele',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (hasVotes && onReset != null)
            IconButton(
              onPressed: onReset,
              tooltip: 'Tercihleri Sıfırla',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              icon: Icon(
                Icons.restart_alt_rounded,
                size: 18,
                color: context.textSecondaryColor,
              ),
            ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onOpenSwipe,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: context.accentPrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                hasVotes ? 'Devam Et' : 'Kaydır',
                style: TextStyle(
                  color: context.onAccentPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Top counter strip above the swipe card stack.
class RecipeTasteDeckHeader extends StatelessWidget {
  final int likedCount;
  final int dislikedCount;
  final int remainingCount;
  final VoidCallback? onBackToList;

  const RecipeTasteDeckHeader({
    super.key,
    required this.likedCount,
    required this.dislikedCount,
    required this.remainingCount,
    this.onBackToList,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatPill(label: '💚 $likedCount', background: context.pastelSageTint, foreground: context.accentPrimary),
        const SizedBox(width: 6),
        _StatPill(label: '👎 $dislikedCount', background: context.pastelBlushTint, foreground: context.accentDanger),
        const Spacer(),
        if (remainingCount > 0)
          Text(
            '$remainingCount kart kaldı',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        if (onBackToList != null) ...[
          const SizedBox(width: 8),
          TextButton(
            onPressed: onBackToList,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Listeye Dön',
              style: TextStyle(
                color: context.accentPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Empty state card shown when all recipes in the swipe deck are rated.
class RecipeTasteDeckEmptyState extends StatelessWidget {
  final int likedCount;
  final int dislikedCount;
  final VoidCallback? onResetPreferences;
  final VoidCallback? onBackToList;

  const RecipeTasteDeckEmptyState({
    super.key,
    required this.likedCount,
    required this.dislikedCount,
    this.onResetPreferences,
    this.onBackToList,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BioMinimalUi.cardDecoration(context, radius: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🍽️', style: TextStyle(fontSize: 42)),
          const SizedBox(height: 10),
          Text(
            'Bu destedeki tarifleri tamamladın',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '💚 $likedCount sevilen · 👎 $dislikedCount elenen tercihin önerilere ve haftalık planına uygulanıyor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (onResetPreferences != null)
                OutlinedButton.icon(
                  onPressed: onResetPreferences,
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Tercihleri Sıfırla'),
                ),
              if (onBackToList != null)
                ElevatedButton(
                  onPressed: onBackToList,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.accentPrimary,
                    foregroundColor: context.onAccentPrimary,
                    elevation: 0,
                  ),
                  child: const Text('Listeye Dön'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _StatPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final double size;
  final IconData icon;
  final double iconSize;
  final String tooltip;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  const _CircleActionBtn({
    required this.size,
    required this.icon,
    required this.iconSize,
    required this.tooltip,
    required this.background,
    required this.foreground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: Material(
          color: background,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: iconSize, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
