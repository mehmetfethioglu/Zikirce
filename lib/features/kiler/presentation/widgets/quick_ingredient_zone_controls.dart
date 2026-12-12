import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';

/// Freshness preset options for quick unbarcoded pantry additions.
enum QuickFreshnessPreset {
  standard('Standart', '✨', null),
  freshShort('Taze 2-3g', '🌿', 3),
  homemadeLong('Ev Yapımı 6 Ay', '🏺', 180);

  final String label;
  final String emoji;
  final int? overrideShelfDays;

  const QuickFreshnessPreset(this.label, this.emoji, this.overrideShelfDays);

  /// Resolves the effective storage zone considering manual override and preset.
  StorageZone resolveZone(StorageZone defaultZone, StorageZone? overrideZone) {
    if (overrideZone != null) return overrideZone;
    if (this == QuickFreshnessPreset.homemadeLong &&
        defaultZone != StorageZone.freezer) {
      return StorageZone.pantry;
    }
    return defaultZone;
  }

  /// Resolves shelf life days for the given resolved storage zone.
  int resolveShelfDays(int defaultDays, StorageZone resolvedZone) {
    if (resolvedZone == StorageZone.freezer) return 90;
    return overrideShelfDays ?? defaultDays;
  }

  /// Applies this freshness preset and optional zone override to a parsed draft.
  DraftPantryAddition applyToDraft(
    DraftPantryAddition draft,
    StorageZone? overrideZone,
  ) {
    final zone = resolveZone(draft.storageZone, overrideZone);
    return draft.copyWith(
      storageZone: zone,
      shelfDays: resolveShelfDays(draft.shelfDays, zone),
    );
  }

  /// Builds a draft addition from a template with freshness/zone overrides.
  DraftPantryAddition buildTemplateDraft(
    QuickIngredientTemplate tpl, {
    required StorageZone? overrideZone,
    required UnbarcodedSourceChannel sourceChannel,
  }) {
    final zone = resolveZone(tpl.defaultZone, overrideZone);
    return DraftPantryAddition.fromTemplate(
      tpl,
      overrideZone: zone,
      overrideShelfDays: resolveShelfDays(tpl.defaultShelfDays, zone),
      sourceChannel: sourceChannel,
    );
  }
}

/// Horizontal controls for selecting freshness preset and storage zone override.
class QuickFreshnessAndZoneControls extends StatelessWidget {
  final QuickFreshnessPreset selectedFreshness;
  final StorageZone? overrideZone;
  final ValueChanged<QuickFreshnessPreset> onFreshnessChanged;
  final ValueChanged<StorageZone?> onZoneChanged;

  const QuickFreshnessAndZoneControls({
    super.key,
    required this.selectedFreshness,
    required this.overrideZone,
    required this.onFreshnessChanged,
    required this.onZoneChanged,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      color: context.textSecondaryColor,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text('Tazelik:', style: labelStyle),
              const SizedBox(width: 6),
              ...QuickFreshnessPreset.values.map(
                (preset) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: QuickOptionPillChip(
                    label: '${preset.emoji} ${preset.label}',
                    selected: selectedFreshness == preset,
                    accentColor: AppColors.cautionGold,
                    onTap: () => onFreshnessChanged(preset),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text('Konum:', style: labelStyle),
              const SizedBox(width: 6),
              QuickOptionPillChip(
                label: '✨ Otomatik',
                selected: overrideZone == null,
                accentColor: AppColors.primaryEmerald,
                onTap: () => onZoneChanged(null),
              ),
              ...StorageZone.values.map(
                (z) => Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: QuickOptionPillChip(
                    label: '${z.emoji} ${z.label}',
                    selected: overrideZone == z,
                    accentColor: AppColors.primaryEmerald,
                    onTap: () => onZoneChanged(z),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Compact selectable pill chip used for freshness and storage zone options.
class QuickOptionPillChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const QuickOptionPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accentColor : context.cardBorderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? accentColor : context.textSecondaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
