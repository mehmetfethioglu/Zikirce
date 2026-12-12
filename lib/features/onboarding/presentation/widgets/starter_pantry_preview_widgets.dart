import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';

/// Rounded badge pill displayed at the top of an onboarding slide.
class StarterSlideBadgePill extends StatelessWidget {
  final String text;
  final Color color;

  const StarterSlideBadgePill({
    super.key,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Live matching recipe preview banner updating as the user toggles starter staples.
class StarterLiveRecipePreviewCard extends StatelessWidget {
  final int selectedCount;
  final int readyCount;
  final List<String> previewTitles;

  const StarterLiveRecipePreviewCard({
    super.key,
    required this.selectedCount,
    required this.readyCount,
    required this.previewTitles,
  });

  @override
  Widget build(BuildContext context) {
    final String headline = selectedCount == 0
        ? 'En az birkaç ürün seçerek anlık tarif önerilerini gör.'
        : readyCount > 0
            ? 'Seçtiklerinle hemen yapabileceğin $readyCount tarif hazır!'
            : previewTitles.isNotEmpty
                ? 'Seçtiklerinle neredeyse hazır tarifler bulundu!'
                : 'Seçtiğin $selectedCount ürün kilerine eklenecek.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: context.pastelSageTint,
        accentBorder: AppColors.primaryEmerald.withValues(alpha: 0.32),
        radius: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: AppColors.primaryEmerald,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  headline,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (previewTitles.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: previewTitles
                  .map(
                    (title) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🍳 $title',
                        style: TextStyle(
                          color: context.textPrimaryColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Selectable chip wrap for starter kitchen staples.
class StarterStaplesChipWrap extends StatelessWidget {
  final List<QuickIngredientTemplate> templates;
  final Set<String> selectedTags;
  final ValueChanged<String> onToggleTag;

  const StarterStaplesChipWrap({
    super.key,
    required this.templates,
    required this.selectedTags,
    required this.onToggleTag,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: templates.map((tpl) {
        final selected = selectedTags.contains(tpl.tag);
        return FilterChip(
          selected: selected,
          onSelected: (_) => onToggleTag(tpl.tag),
          label: Text('${tpl.emoji} ${tpl.name}'),
          selectedColor: AppColors.primaryEmerald.withValues(alpha: 0.16),
          checkmarkColor: AppColors.primaryEmerald,
          labelStyle: TextStyle(
            color:
                selected ? AppColors.primaryEmerald : context.textPrimaryColor,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        );
      }).toList(),
    );
  }
}
