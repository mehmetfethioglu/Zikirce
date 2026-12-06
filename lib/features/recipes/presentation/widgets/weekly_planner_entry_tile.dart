import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kilerce_logo_mark.dart';
import '../../domain/recipe_models.dart';
import 'recipe_match_card.dart';
import 'recipe_visual_header.dart';

class WeeklyMealEntryTile extends StatelessWidget {
  final MealPlanEntry entry;
  final KilerRecipe? recipe;
  final bool isReadyInPantry;
  final int missingCount;
  final VoidCallback onOpen;
  final VoidCallback onMarkCooked;
  final VoidCallback onRemove;

  const WeeklyMealEntryTile({
    super.key,
    required this.entry,
    required this.recipe,
    required this.isReadyInPantry,
    required this.missingCount,
    required this.onOpen,
    required this.onMarkCooked,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final KilerRecipe? resolvedRecipe = recipe;
    final title = resolvedRecipe?.title ?? entry.recipeId;
    final minutes = resolvedRecipe == null
        ? 0
        : (resolvedRecipe.totalMinutes > 0
            ? resolvedRecipe.totalMinutes
            : resolvedRecipe.prepMinutes);
    final String subtitleText = resolvedRecipe != null
        ? '${entry.servings} kişilik • $minutes dk • ${resolvedRecipe.scaledCalories(entry.servings)} kcal'
        : '${entry.servings} kişilik';

    return Container(
      height: 172,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: entry.isCooked
              ? AppColors.primaryEmerald.withValues(alpha: 0.85)
              : context.cardBorderColor,
          width: entry.isCooked ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (resolvedRecipe != null)
              RecipeVisualHeader(
                recipe: resolvedRecipe,
                height: 172,
                showOverlays: false,
                borderRadius: BorderRadius.zero,
              )
            else
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF10241C), Color(0xFF0A1410)],
                  ),
                ),
                child: Center(
                  child: KilerceLogoMark(
                    size: 52,
                    borderRadius: 14,
                    showShadow: false,
                  ),
                ),
              ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x28000000),
                      Color(0x00000000),
                      Color(0xD6060C0A),
                    ],
                    stops: [0.0, 0.42, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onOpen,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(
                children: [
                  if (resolvedRecipe != null) ...[
                    _MealOverlayCircleBadge(
                      tooltip: resolvedRecipe.category,
                      child: Icon(
                        RecipeMatchCard.iconForCategory(resolvedRecipe.category),
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (resolvedRecipe != null && isReadyInPantry)
                    const _MealOverlayCircleBadge(
                      tooltip: 'Kilerde hazır',
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primaryEmerald,
                        size: 17,
                      ),
                    )
                  else if (resolvedRecipe != null && missingCount > 0)
                    _MealOverlayPill(
                      tooltip: '$missingCount malzeme eksik',
                      child: Text(
                        '-$missingCount',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const _MealOverlayCircleBadge(
                      tooltip: 'Tarif bilgisi yok',
                      child: Icon(
                        Icons.shopping_cart_outlined,
                        color: Colors.white70,
                        size: 15,
                      ),
                    ),
                  const Spacer(),
                  if (resolvedRecipe != null) ...[
                    _MealOverlayPill(
                      child: Text(
                        '${resolvedRecipe.baseHealthScore}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Semantics(
                    button: true,
                    label: entry.isCooked ? 'Pişirildi' : 'Pişirdim',
                    child: _MealOverlayCircleButton(
                      tooltip: entry.isCooked ? 'Pişirildi' : 'Pişirdim',
                      backgroundColor: entry.isCooked
                          ? AppColors.primaryEmerald.withValues(alpha: 0.92)
                          : const Color(0x78000000),
                      onTap: onMarkCooked,
                      child: Icon(
                        entry.isCooked
                            ? Icons.check_rounded
                            : Icons.local_dining_rounded,
                        size: entry.isCooked ? 18 : 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Semantics(
                    button: true,
                    label: 'Planlanan Öğünü Sil',
                    child: _MealOverlayCircleButton(
                      tooltip: 'Planlanan Öğünü Sil',
                      backgroundColor: const Color(0x78000000),
                      onTap: onRemove,
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealOverlayCircleBadge extends StatelessWidget {
  final String tooltip;
  final Widget child;
  const _MealOverlayCircleBadge({required this.tooltip, required this.child});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0x78000000),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: child,
      ),
    );
  }
}

class _MealOverlayPill extends StatelessWidget {
  final String? tooltip;
  final Widget child;
  const _MealOverlayPill({this.tooltip, required this.child});

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0x78000000),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: child,
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}

class _MealOverlayCircleButton extends StatelessWidget {
  final String tooltip;
  final Color backgroundColor;
  final VoidCallback onTap;
  final Widget child;
  const _MealOverlayCircleButton({
    required this.tooltip,
    required this.backgroundColor,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
