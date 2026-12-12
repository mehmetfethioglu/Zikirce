import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../settings/presentation/widgets/recipe_photo_feedback_sheet.dart';
import '../../domain/recipe_models.dart';
import 'recipe_detail_banner_ad.dart';
import 'recipe_detail_header_widgets.dart';
import 'recipe_detail_ingredients_card.dart';
import 'recipe_detail_steps_and_footer.dart';
import 'recipe_visual_header.dart';

enum RecipeMenuAction { pickPhoto, removePhoto, deleteCustom }

/// Hero SliverAppBar for [RecipeDetailScreen] with favorite toggle and optional photo/delete menu.
class RecipeHeroSliverAppBar extends StatelessWidget {
  final KilerRecipe recipe;
  final bool isFavorite;
  final bool hasCustomPhoto;
  final VoidCallback? onToggleFavorite;
  final ValueChanged<RecipeMenuAction> onMenuAction;
  final bool hasPickPhoto;
  final bool hasRemovePhoto;
  final bool hasDeleteCustom;

  const RecipeHeroSliverAppBar({
    super.key,
    required this.recipe,
    required this.isFavorite,
    required this.hasCustomPhoto,
    required this.onToggleFavorite,
    required this.onMenuAction,
    required this.hasPickPhoto,
    required this.hasRemovePhoto,
    required this.hasDeleteCustom,
  });

  @override
  Widget build(BuildContext context) {
    final bool showMenu = hasPickPhoto || hasRemovePhoto || hasDeleteCustom;
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      stretch: true,
      backgroundColor: context.surfaceColor,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Center(
          child: RecipeDetailCircleButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Geri',
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      actions: [
        if (onToggleFavorite != null)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Center(
              child: RecipeDetailCircleButton(
                icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                iconColor: isFavorite ? AppColors.dangerRed : Colors.white,
                tooltip: isFavorite ? 'Favoriden Çıkar' : 'Favorilere Ekle',
                onTap: onToggleFavorite!,
              ),
            ),
          ),
        if (showMenu)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0x99091410),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: PopupMenuButton<RecipeMenuAction>(
                  tooltip: 'Diğer İşlemler',
                  icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  onSelected: onMenuAction,
                  itemBuilder: (_) => [
                    if (hasPickPhoto)
                      PopupMenuItem(
                        value: RecipeMenuAction.pickPhoto,
                        child: Row(
                          children: [
                            const Icon(Icons.add_a_photo_rounded, size: 18, color: AppColors.primaryEmerald),
                            const SizedBox(width: 10),
                            Text(hasCustomPhoto ? 'Fotoğrafı Değiştir' : 'Gerçek Fotoğraf Ekle'),
                          ],
                        ),
                      ),
                    if (hasRemovePhoto)
                      const PopupMenuItem(
                        value: RecipeMenuAction.removePhoto,
                        child: Row(
                          children: [
                            Icon(Icons.hide_image_outlined, size: 18, color: AppColors.cautionGold),
                            SizedBox(width: 10),
                            Text('Fotoğrafı Kaldır'),
                          ],
                        ),
                      ),
                    if (hasDeleteCustom)
                      const PopupMenuItem(
                        value: RecipeMenuAction.deleteCustom,
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.dangerRed),
                            SizedBox(width: 10),
                            Text('Özel Tarifi Sil', style: TextStyle(color: AppColors.dangerRed)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: RecipeVisualHeader(
          recipe: recipe,
          height: 250,
          heroMode: true,
          showOverlays: false,
          borderRadius: BorderRadius.zero,
        ),
      ),
    );
  }
}

/// Main SliverList body of [RecipeDetailScreen] containing metrics, ingredients, inline ad, and steps.
class RecipeDetailBodySliver extends StatelessWidget {
  final EvaluatedRecipeMatch match;
  final int servings;
  final List<int> presets;
  final bool hasCustomPhoto;
  final bool missingAdded;
  final Set<int> completedSteps;
  final int? activeTimerStepIndex;
  final bool isTimerPaused;
  final int remainingSeconds;
  final int? Function(String) extractMinutes;
  final ValueChanged<int> onSelectServings;
  final VoidCallback onAddMissingToShopping;
  final ValueChanged<int> onToggleStepCompleted;
  final void Function(int, int) onStartTimer;
  final VoidCallback onTogglePauseTimer;
  final VoidCallback onCancelTimer;
  final VoidCallback? onOpenCookingMode;

  const RecipeDetailBodySliver({
    super.key,
    required this.match,
    required this.servings,
    required this.presets,
    required this.hasCustomPhoto,
    required this.missingAdded,
    required this.completedSteps,
    required this.activeTimerStepIndex,
    required this.isTimerPaused,
    required this.remainingSeconds,
    required this.extractMinutes,
    required this.onSelectServings,
    required this.onAddMissingToShopping,
    required this.onToggleStepCompleted,
    required this.onStartTimer,
    required this.onTogglePauseTimer,
    required this.onCancelTimer,
    this.onOpenCookingMode,
  });

  @override
  Widget build(BuildContext context) {
    final recipe = match.recipe;
    final totalMin = recipe.totalMinutes > 0 ? recipe.totalMinutes : recipe.prepMinutes;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          Text(
            recipe.title,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 21, fontWeight: FontWeight.w800, height: 1.22, letterSpacing: -0.3),
          ),
          const SizedBox(height: 6),
          Text(
            '${recipe.category} • ${recipe.originCity} • $totalMin dk • ${recipe.cookingMethod.label}',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
          if (!hasCustomPhoto) ...[
            const SizedBox(height: 10),
            _PhotoFeedbackBanner(recipeTitle: recipe.title),
          ],
          const SizedBox(height: 16),
          RecipeDetailMetricStrip(match: match),
          if (!match.isProfileSafe) ...[
            const SizedBox(height: 12),
            RecipeDetailAlertBanner(
              icon: Icons.warning_amber_rounded,
              color: AppColors.dangerRed,
              text: 'Aile Profili: ${match.profileWarnings.join(' • ')}',
            ),
          ],
          if (match.preventsFoodWaste) ...[
            const SizedBox(height: 12),
            RecipeDetailAlertBanner(
              icon: Icons.eco_rounded,
              color: AppColors.cautionGold,
              text: 'İsraf Önleyici: ${{...match.expiringIngredientsUsed.map((e) => e.name), ...match.longWaitingIngredientsUsed.map((e) => e.name)}.join(', ')} değerlendirilir.',
            ),
          ],
          const SizedBox(height: 16),
          RecipeDetailPortionNutritionCard(
            recipe: recipe,
            presets: presets,
            selectedServings: servings,
            onSelectServings: onSelectServings,
          ),
          const SizedBox(height: 22),
          _IngredientsSection(
            match: match,
            servings: servings,
            missingAdded: missingAdded,
            onAddMissingToShopping: onAddMissingToShopping,
          ),
          const RecipeDetailBannerAd(),
          const SizedBox(height: 22),
          _StepsAndFooterSection(
            recipe: recipe,
            completedSteps: completedSteps,
            activeTimerStepIndex: activeTimerStepIndex,
            isTimerPaused: isTimerPaused,
            remainingSeconds: remainingSeconds,
            extractMinutes: extractMinutes,
            onToggleStepCompleted: onToggleStepCompleted,
            onStartTimer: onStartTimer,
            onTogglePauseTimer: onTogglePauseTimer,
            onCancelTimer: onCancelTimer,
            onOpenCookingMode: onOpenCookingMode,
          ),
        ]),
      ),
    );
  }
}

class _IngredientsSection extends StatelessWidget {
  final EvaluatedRecipeMatch match;
  final int servings;
  final bool missingAdded;
  final VoidCallback onAddMissingToShopping;

  const _IngredientsSection({
    required this.match,
    required this.servings,
    required this.missingAdded,
    required this.onAddMissingToShopping,
  });

  @override
  Widget build(BuildContext context) {
    final recipe = match.recipe;
    final expiringTags = match.expiringIngredientsUsed.map((e) => e.normalizedTag).toSet();
    final availableTags = <String>{...match.matchedRequiredTags, ...match.matchedOptionalTags};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Malzemeler ($servings Porsiyon)',
          style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (recipe.ingredients.isNotEmpty)
          RecipeDetailIngredientsCard(
            ingredients: recipe.ingredients,
            targetServings: servings,
            baseServings: recipe.defaultServings,
            availableTags: availableTags,
            missingRequiredTags: match.missingRequiredTags,
            expiringTags: expiringTags,
          )
        else
          RecipeDetailTagFallbackCard(match: match),
        if (match.missingRequiredTags.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: missingAdded ? null : onAddMissingToShopping,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cautionGold,
                side: const BorderSide(color: AppColors.cautionGold),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(missingAdded ? Icons.check_circle_rounded : Icons.add_shopping_cart_rounded, size: 18),
              label: Text(
                missingAdded
                    ? 'Eksikler Alışveriş Listesine Eklendi'
                    : 'Eksik ${match.missingRequiredTags.length} Malzemeyi Listeye Ekle',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepsAndFooterSection extends StatelessWidget {
  final KilerRecipe recipe;
  final Set<int> completedSteps;
  final int? activeTimerStepIndex;
  final bool isTimerPaused;
  final int remainingSeconds;
  final int? Function(String) extractMinutes;
  final ValueChanged<int> onToggleStepCompleted;
  final void Function(int, int) onStartTimer;
  final VoidCallback onTogglePauseTimer;
  final VoidCallback onCancelTimer;
  final VoidCallback? onOpenCookingMode;

  const _StepsAndFooterSection({
    required this.recipe,
    required this.completedSteps,
    required this.activeTimerStepIndex,
    required this.isTimerPaused,
    required this.remainingSeconds,
    required this.extractMinutes,
    required this.onToggleStepCompleted,
    required this.onStartTimer,
    required this.onTogglePauseTimer,
    required this.onCancelTimer,
    required this.onOpenCookingMode,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hazırlanışı',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            if (recipe.steps.isNotEmpty && onOpenCookingMode != null) ...[
              const SizedBox(width: 8),
              ActionChip(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.play_circle_outline_rounded, size: 15, color: AppColors.primaryEmerald),
                label: const Text(
                  'Pişirme Modu',
                  style: TextStyle(color: AppColors.primaryEmerald, fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                onPressed: onOpenCookingMode,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        ...recipe.steps.asMap().entries.map((entry) {
          final idx = entry.key;
          final timerMinutes = extractMinutes(entry.value);
          final isTimerActive = activeTimerStepIndex == idx;
          return RecipeDetailStepTile(
            stepNumber: idx + 1,
            stepText: entry.value,
            isCompleted: completedSteps.contains(idx),
            timerMinutes: timerMinutes,
            isTimerActive: isTimerActive,
            isTimerPaused: isTimerActive && isTimerPaused,
            remainingSeconds: isTimerActive ? remainingSeconds : 0,
            onToggleComplete: () => onToggleStepCompleted(idx),
            onStartTimer: timerMinutes != null ? () => onStartTimer(idx, timerMinutes) : null,
            onTogglePauseTimer: isTimerActive ? onTogglePauseTimer : null,
            onCancelTimer: isTimerActive ? onCancelTimer : null,
          );
        }),
        if (recipe.chefTip.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          RecipeDetailChefTipCard(tip: recipe.chefTip),
        ],
        const SizedBox(height: 16),
        if (recipe.cleanLabelBadges.isNotEmpty)
          Text(
            recipe.cleanLabelBadges.join(' • '),
            style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        if (recipe.sourceReference.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Kaynak: ${recipe.sourceReference}',
            style: TextStyle(color: context.textSecondaryColor.withValues(alpha: 0.8), fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _PhotoFeedbackBanner extends StatelessWidget {
  final String recipeTitle;
  const _PhotoFeedbackBanner({required this.recipeTitle});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => RecipePhotoFeedbackSheet.show(context, initialRecipeTitle: recipeTitle),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: context.pastelSageTint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.accentPrimary.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.photo_camera_outlined, size: 16, color: context.accentPrimary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Görsel temsilidir · Yaptığınız tarifin fotoğrafını paylaşın',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.textPrimaryColor, fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            Text('Gönder', style: TextStyle(color: context.accentPrimary, fontSize: 11.5, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
