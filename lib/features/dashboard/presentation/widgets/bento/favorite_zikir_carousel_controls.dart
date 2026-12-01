import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../zikir/providers/zikir_providers.dart';
import '../../../providers/dashboard_providers.dart';

/// Favori zikir kartının alt gezinme, sayaç rozeti ve başlatma çubuğu.
class FavoriteZikirBottomBar extends StatelessWidget {
  final FavoriteZikirCardItem item;
  final int count;
  final int currentIndex;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<int> onSelectIndex;

  const FavoriteZikirBottomBar({
    super.key,
    required this.item,
    required this.count,
    required this.currentIndex,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FavoriteZikirTotalBadge(item: item),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ZikirSwipeDotsIndicator(
                  key: const Key('favorite_zikir_dots_indicator'),
                  count: count,
                  currentIndex: currentIndex,
                  onPrevious: onPrevious,
                  onNext: onNext,
                  onSelectIndex: onSelectIndex,
                ),
              ),
            ),
          ),
        ),
        FavoriteZikirStartButton(item: item),
      ],
    );
  }
}

class FavoriteZikirTotalBadge extends StatelessWidget {
  final FavoriteZikirCardItem item;

  const FavoriteZikirTotalBadge({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalBadgeText = item.effectiveTotal > 0
        ? '${formatCompactNumber(item.effectiveTotal)} ${l10n.isTurkish ? 'kez' : 'x'}'
        : (l10n.isTurkish ? 'Yeni' : 'New');

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Container(
        key: Key('favorite_zikir_total_badge_${item.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: isDark ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          totalBadgeText,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: colors.accentText,
          ),
        ),
      ),
    );
  }
}

class FavoriteZikirStartButton extends ConsumerWidget {
  final FavoriteZikirCardItem item;

  const FavoriteZikirStartButton({super.key, required this.item});

  Future<void> _continueZikir(BuildContext context, WidgetRef ref) async {
    HapticService.selectionClick();
    try {
      await ref.read(selectedZikirIdProvider.notifier).select(item.id);
    } catch (e) {
      debugPrint('[FavoriteZikirsCarouselCard] Failed to select zikir: $e');
    }
    if (context.mounted) {
      context.go('/zikir');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeFgColor = colors.activeNavIconColor == const Color(0xFF000000)
        ? Colors.black
        : Colors.white;

    return TextButton.icon(
      key: Key('favorite_zikir_continue_${item.id}'),
      onPressed: () => _continueZikir(context, ref),
      style: TextButton.styleFrom(
        backgroundColor: item.isActive
            ? colors.accent
            : colors.accent.withValues(alpha: isDark ? 0.22 : 0.12),
        foregroundColor: item.isActive ? activeFgColor : colors.accentText,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
      icon: const Icon(Icons.fingerprint_rounded, size: 14),
      label: Text(
        l10n.isTurkish ? 'Zikre Başla' : 'Start Dhikr',
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class ZikirSwipeDotsIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<int> onSelectIndex;

  const ZikirSwipeDotsIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectIndex,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPrevious,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
            child: Icon(
              Icons.chevron_left_rounded,
              size: 13,
              color: onPrevious != null
                  ? colors.secondaryTextAlt
                  : colors.secondaryTextAlt.withValues(alpha: 0.28),
            ),
          ),
        ),
        const SizedBox(width: 1),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(count, (idx) {
            final isSelected = idx == currentIndex;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelectIndex(idx),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 12 : 4.5,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.accent
                        : colors.accent.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(width: 1),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onNext,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 13,
              color: onNext != null
                  ? colors.secondaryTextAlt
                  : colors.secondaryTextAlt.withValues(alpha: 0.28),
            ),
          ),
        ),
      ],
    );
  }
}

class EmptyZikirCarouselHint extends StatelessWidget {
  const EmptyZikirCarouselHint({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticService.selectionClick();
            context.go('/zikir');
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.borderStroke),
            ),
            child: Row(
              children: [
                Icon(Icons.fingerprint_rounded, color: colors.accent, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.isTurkish
                        ? 'İlk zikrine başlamak için zikirmatiği aç'
                        : 'Open dhikr counter to begin your first dhikr',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.secondaryTextAlt),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zikir slaytı arka plan süsleme çizicisi.
class ZikirSlideOrnamentPainter extends CustomPainter {
  final Color color;

  const ZikirSlideOrnamentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final topRight = Offset(size.width - 14, 14);
    canvas.drawCircle(topRight, 24, paint);
    canvas.drawCircle(topRight, 38, paint);

    const topLeft = Offset(14, 14);
    canvas.drawCircle(topLeft, 28, paint);
  }

  @override
  bool shouldRepaint(covariant ZikirSlideOrnamentPainter oldDelegate) =>
      oldDelegate.color != color;
}
