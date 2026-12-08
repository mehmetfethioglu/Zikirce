import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'recipe_taste_controls.dart';

/// Modal bottom sheet holding weekly planner settings and secondary actions
/// (progressive disclosure) so the home meal feed remains uncluttered.
class MealPlanSetupSheet extends StatefulWidget {
  final MealPlanPreset selectedPreset;
  final int planServings;
  final bool hasEntries;
  final int gapsCount;
  final bool isLoading;
  final ValueChanged<MealPlanPreset> onPresetChanged;
  final ValueChanged<int> onServingsChanged;
  final VoidCallback onGenerateSmartWeek;
  final VoidCallback onTransferMissing;
  final VoidCallback onShareWeek;
  final VoidCallback onClearWeek;
  final int likedCount;
  final int dislikedCount;
  final VoidCallback? onOpenTasteSwipe;
  final VoidCallback? onResetTaste;

  const MealPlanSetupSheet({
    super.key,
    required this.selectedPreset,
    required this.planServings,
    required this.hasEntries,
    required this.gapsCount,
    required this.isLoading,
    required this.onPresetChanged,
    required this.onServingsChanged,
    required this.onGenerateSmartWeek,
    required this.onTransferMissing,
    required this.onShareWeek,
    required this.onClearWeek,
    this.likedCount = 0,
    this.dislikedCount = 0,
    this.onOpenTasteSwipe,
    this.onResetTaste,
  });

  static Future<void> show(
    BuildContext context, {
    required MealPlanPreset selectedPreset,
    required int planServings,
    required bool hasEntries,
    required int gapsCount,
    required bool isLoading,
    required ValueChanged<MealPlanPreset> onPresetChanged,
    required ValueChanged<int> onServingsChanged,
    required VoidCallback onGenerateSmartWeek,
    required VoidCallback onTransferMissing,
    required VoidCallback onShareWeek,
    required VoidCallback onClearWeek,
    int likedCount = 0,
    int dislikedCount = 0,
    VoidCallback? onOpenTasteSwipe,
    VoidCallback? onResetTaste,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MealPlanSetupSheet(
        selectedPreset: selectedPreset,
        planServings: planServings,
        hasEntries: hasEntries,
        gapsCount: gapsCount,
        isLoading: isLoading,
        onPresetChanged: onPresetChanged,
        onServingsChanged: onServingsChanged,
        onGenerateSmartWeek: onGenerateSmartWeek,
        onTransferMissing: onTransferMissing,
        onShareWeek: onShareWeek,
        onClearWeek: onClearWeek,
        likedCount: likedCount,
        dislikedCount: dislikedCount,
        onOpenTasteSwipe: onOpenTasteSwipe,
        onResetTaste: onResetTaste,
      ),
    );
  }

  @override
  State<MealPlanSetupSheet> createState() => _MealPlanSetupSheetState();
}

class _MealPlanSetupSheetState extends State<MealPlanSetupSheet> {
  late MealPlanPreset _preset;
  late int _servings;

  @override
  void initState() {
    super.initState();
    _preset = widget.selectedPreset;
    _servings = widget.planServings;
  }

  Future<void> _confirmAndClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Haftayı Temizle'),
        content: const Text(
          'Seçili haftadaki tüm planlı öğünler kaldırılacak. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Temizle', style: TextStyle(color: context.accentDanger)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop(context);
      widget.onClearWeek();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.textSecondaryColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Haftalık Plan Ayarları',
                      style: TextStyle(
                        color: context.textPrimaryColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: context.textSecondaryColor),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: context.subtleSurfaceColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Porsiyon Sayısı',
                        style: TextStyle(
                          color: context.textPrimaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StepperButton(
                      icon: Icons.remove_rounded,
                      onTap: _servings > 1
                          ? () {
                              setState(() => _servings -= 1);
                              widget.onServingsChanged(_servings);
                            }
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '$_servings kişi',
                        style: TextStyle(
                          color: context.textPrimaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _StepperButton(
                      icon: Icons.add_rounded,
                      onTap: _servings < 8
                          ? () {
                              setState(() => _servings += 1);
                              widget.onServingsChanged(_servings);
                            }
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Plan Stili',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MealPlanPreset.values.map((preset) {
                  final selected = _preset == preset;
                  return ChoiceChip(
                    label: Text('${preset.emoji} ${preset.label}'),
                    selected: selected,
                    selectedColor: context.pastelSageTint,
                    backgroundColor: context.subtleSurfaceColor,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: selected ? context.accentPrimary : context.textPrimaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => _preset = preset);
                      widget.onPresetChanged(preset);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text(
                _preset.description,
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12),
              ),
              if (widget.onOpenTasteSwipe != null) ...[
                const SizedBox(height: 12),
                RecipeTasteStatusBanner(
                  likedCount: widget.likedCount,
                  dislikedCount: widget.dislikedCount,
                  onOpenSwipe: () {
                    Navigator.pop(context);
                    widget.onOpenTasteSwipe!();
                  },
                  onReset: widget.onResetTaste,
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: widget.isLoading
                      ? null
                      : () { Navigator.pop(context); widget.onGenerateSmartWeek(); },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.accentPrimary,
                    foregroundColor: context.onAccentPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Akıllı Haftalık Liste Oluştur', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              ),
              if (widget.hasEntries) ...[
                const SizedBox(height: 12),
                if (widget.gapsCount > 0)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.shopping_cart_checkout_rounded, color: context.accentWarm),
                    title: Text(
                      'Eksikleri Alışverişe Aktar (${widget.gapsCount})',
                      style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onTransferMissing();
                    },
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.share_rounded, color: context.accentPrimary),
                  title: Text(
                    'Haftalık Planı Paylaş',
                    style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onShareWeek();
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_outline_rounded, color: context.accentDanger),
                  title: Text(
                    'Haftayı Temizle',
                    style: TextStyle(color: context.accentDanger, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  onTap: _confirmAndClear,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepperButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap == null
              ? context.textSecondaryColor.withValues(alpha: 0.4)
              : context.textPrimaryColor,
        ),
      ),
    );
  }
}
