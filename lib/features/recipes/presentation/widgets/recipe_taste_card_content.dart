import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'recipe_match_card.dart';
import 'recipe_visual_header.dart';

/// Full-bleed recipe card face designed for Mealbird-style left/right taste swiping.
class RecipeTasteCardFace extends StatelessWidget {
  final EvaluatedRecipeMatch match;
  final VoidCallback? onTap;

  const RecipeTasteCardFace({super.key, required this.match, this.onTap});

  @override
  Widget build(BuildContext context) {
    final KilerRecipe recipe = match.recipe;
    final TurkishRegionMeta? regionMeta =
        TurkishRegionRegistry.findById(recipe.regionId);
    final bool showRegion =
        regionMeta != null && regionMeta.id != TurkishRegionRegistry.tumTurkiye;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RecipeVisualHeader(
              recipe: recipe,
              height: 360,
              showOverlays: false,
              borderRadius: BorderRadius.zero,
            ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x55000000),
                      Color(0x00000000),
                      Color(0xE8060C0A),
                    ],
                    stops: [0.0, 0.38, 1.0],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _CardGlassPill(
                                  icon: RecipeMatchCard.iconForCategory(recipe.category),
                                  label: recipe.category,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (showRegion) ...[
                              _CardGlassPill(label: regionMeta.shortLabel),
                              const SizedBox(width: 6),
                            ],
                            _CardGlassPill(
                              label: '${match.combinedHealthScore} puan',
                              accent: AppColors.primaryEmerald,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _PantryReadyPill(match: match),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: _CardBottomMeta(match: match),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBottomMeta extends StatelessWidget {
  final EvaluatedRecipeMatch match;

  const _CardBottomMeta({required this.match});

  @override
  Widget build(BuildContext context) {
    final KilerRecipe recipe = match.recipe;
    final int minutes =
        recipe.totalMinutes > 0 ? recipe.totalMinutes : recipe.prepMinutes;
    final List<String> tagPreview = recipe.requiredTags.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          recipe.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19.5,
            fontWeight: FontWeight.w800,
            height: 1.18,
            letterSpacing: -0.3,
          ),
        ),
        if (recipe.subtitle.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            recipe.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 12,
              height: 1.28,
            ),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          '$minutes dk • ${recipe.calories} kcal • ${recipe.proteinGrams}g protein',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (tagPreview.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tagPreview.map((tag) {
              final inPantry = match.matchedRequiredTags.contains(tag);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: inPantry
                      ? AppColors.primaryEmerald.withValues(alpha: 0.28)
                      : const Color(0x66000000),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: inPantry
                        ? AppColors.primaryEmerald
                        : Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  QuickIngredientCatalog.displayNameForTag(tag),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 14,
              color: Colors.white.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 4),
            Text(
              'Detaylar için dokun',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Progressive right/left stamp overlay shown while dragging a taste card.
class RecipeTasteSwipeStampOverlay extends StatelessWidget {
  final double progress;
  const RecipeTasteSwipeStampOverlay({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final double clamped = progress.clamp(-1.0, 1.0);
    if (clamped.abs() < 0.06) return const SizedBox.shrink();
    final bool isLike = clamped > 0;
    final double opacity = ((clamped.abs() - 0.06) / 0.65).clamp(0.0, 1.0);
    final Color color = isLike ? AppColors.primaryEmerald : AppColors.dangerRed;

    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: color.withValues(alpha: opacity * 0.16),
          border: Border.all(color: color.withValues(alpha: opacity * 0.85), width: 2.5),
        ),
        padding: const EdgeInsets.all(22),
        alignment: isLike ? Alignment.topLeft : Alignment.topRight,
        child: Opacity(
          opacity: opacity,
          child: Transform.rotate(
            angle: isLike ? -0.14 : 0.14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isLike ? 'SEVDİM' : 'SEVMEDİM',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PantryReadyPill extends StatelessWidget {
  final EvaluatedRecipeMatch match;

  const _PantryReadyPill({required this.match});

  @override
  Widget build(BuildContext context) {
    final String text = !match.isProfileSafe
        ? 'Aile profili uyarısı'
        : match.isReadyToCook
            ? 'Kilerde tüm malzemeler hazır'
            : '${match.missingRequiredTags.length} malzeme eksik';
    final Color dotColor = !match.isProfileSafe
        ? AppColors.dangerRed
        : (match.isReadyToCook ? AppColors.primaryEmerald : AppColors.cautionGold);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x88000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardGlassPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color? accent;

  const _CardGlassPill({this.icon, required this.label, this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x85000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (accent ?? Colors.white).withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
