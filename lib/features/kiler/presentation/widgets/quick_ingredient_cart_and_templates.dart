import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import 'quick_ingredient_zone_controls.dart';

/// Preview strip displaying queued draft additions with quick remove/clear actions.
class QuickDraftCartPreviewStrip extends StatelessWidget {
  final List<DraftPantryAddition> drafts;
  final ValueChanged<int> onRemoveAt;
  final VoidCallback onClearAll;

  const QuickDraftCartPreviewStrip({
    super.key,
    required this.drafts,
    required this.onRemoveAt,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.primaryEmerald.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryEmerald.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '🧺 Sepet Önizleme (${drafts.length} ürün)',
                style: const TextStyle(
                  color: AppColors.primaryEmerald,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: onClearAll,
                child: Text(
                  'Temizle',
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: drafts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) => _DraftCartChip(
                draft: drafts[index],
                onRemove: () => onRemoveAt(index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftCartChip extends StatelessWidget {
  final DraftPantryAddition draft;
  final VoidCallback onRemove;

  const _DraftCartChip({required this.draft, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.primaryEmerald.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${draft.emoji} ${draft.name} • ${draft.unitLabel}',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 5),
          InkWell(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 14,
              color: context.textSecondaryColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid displaying quick ingredient templates for the active source channel.
class QuickTemplateGridSection extends StatelessWidget {
  final List<QuickIngredientTemplate> templates;
  final Set<String> existingTags;
  final Set<String> selectedTags;
  final QuickFreshnessPreset selectedFreshness;
  final StorageZone? overrideZone;
  final ValueChanged<QuickIngredientTemplate> onToggleTemplate;

  const QuickTemplateGridSection({
    super.key,
    required this.templates,
    required this.existingTags,
    required this.selectedTags,
    required this.selectedFreshness,
    required this.overrideZone,
    required this.onToggleTemplate,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: templates.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.45,
      ),
      itemBuilder: (context, index) {
        final tpl = templates[index];
        final targetZone =
            selectedFreshness.resolveZone(tpl.defaultZone, overrideZone);
        final targetDays = selectedFreshness.resolveShelfDays(
          tpl.defaultShelfDays,
          targetZone,
        );
        return QuickTemplateSelectTile(
          template: tpl,
          targetZone: targetZone,
          targetDays: targetDays,
          isAlreadyInPantry: existingTags.contains(tpl.tag),
          isSelected: selectedTags.contains(tpl.tag),
          onTap: () => onToggleTemplate(tpl),
        );
      },
    );
  }
}

/// Selectable tile card representing a single quick ingredient template.
class QuickTemplateSelectTile extends StatelessWidget {
  final QuickIngredientTemplate template;
  final StorageZone targetZone;
  final int targetDays;
  final bool isAlreadyInPantry;
  final bool isSelected;
  final VoidCallback onTap;

  const QuickTemplateSelectTile({
    super.key,
    required this.template,
    required this.targetZone,
    required this.targetDays,
    required this.isAlreadyInPantry,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected
        ? AppColors.primaryEmerald.withValues(alpha: 0.16)
        : isAlreadyInPantry
            ? AppColors.primaryEmerald.withValues(alpha: 0.06)
            : Theme.of(context).scaffoldBackgroundColor;

    final borderColor = isSelected
        ? AppColors.primaryEmerald
        : isAlreadyInPantry
            ? AppColors.primaryEmerald.withValues(alpha: 0.45)
            : context.cardBorderColor;

    final subtitleText = isSelected
        ? '✓ Seçildi • ${targetZone.emoji} ${targetDays}g'
        : isAlreadyInPantry
            ? 'Dolapta Var • ${template.defaultUnit}'
            : '${targetZone.emoji} ${targetDays}g • ${template.defaultUnit}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Text(template.emoji, style: const TextStyle(fontSize: 21)),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    template.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected || isAlreadyInPantry
                          ? AppColors.primaryEmerald
                          : context.textSecondaryColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.add_circle_outline_rounded,
              color: AppColors.primaryEmerald,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

/// Primary bottom CTA button saving queued draft additions to the pantry.
class QuickSheetSaveFooter extends StatelessWidget {
  final int draftCount;
  final bool isSaving;
  final VoidCallback onSave;

  const QuickSheetSaveFooter({
    super.key,
    required this.draftCount,
    required this.isSaving,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: (draftCount == 0 || isSaving) ? null : onSave,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryEmerald,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              context.textPrimaryColor.withValues(alpha: 0.12),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: isSaving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_circle_rounded, size: 20),
        label: Text(
          draftCount == 0
              ? 'Ürün Seçin veya Yukarı Yazın'
              : 'Seçili $draftCount Ürünü Kilere Kaydet',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
