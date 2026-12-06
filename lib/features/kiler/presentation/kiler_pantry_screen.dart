import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../recipes/domain/meal_module_notifier.dart';
import '../../recipes/presentation/kitchen_prompt_actions.dart';
import '../../recipes/presentation/widgets/kitchen_checkin_sheets.dart';
import '../../recipes/presentation/widgets/pantry_waste_rescue_card.dart';
import '../domain/kiler_models.dart';
import '../domain/kiler_service.dart';
import 'widgets/pantry_header_widgets.dart';
import 'widgets/pantry_item_card.dart';
import 'widgets/quick_ingredient_add_sheet.dart';

class KilerPantryScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenRecipesTab;
  final VoidCallback onOpenScannerTab;
  final VoidCallback onOpenShoppingTab;

  const KilerPantryScreen({
    super.key,
    required this.onOpenRecipesTab,
    required this.onOpenScannerTab,
    required this.onOpenShoppingTab,
  });

  @override
  ConsumerState<KilerPantryScreen> createState() => _KilerPantryScreenState();
}

class _KilerPantryScreenState extends ConsumerState<KilerPantryScreen> {
  StorageZone? _selectedZone;

  String _shortZoneLabel(StorageZone zone) {
    switch (zone) {
      case StorageZone.fridge:
        return 'Buzdolabı';
      case StorageZone.pantry:
        return 'Kiler';
      case StorageZone.freezer:
        return 'Dondurucu';
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePrompts = ref.watch(
      mealModuleNotifierProvider.select((s) => s.activePrompts),
    );
    final wasteRescueMatches = ref.watch(
      mealModuleNotifierProvider.select((s) => s.wasteRescueMatches),
    );
    final currentWeekMondayIso = ref.watch(
      mealModuleNotifierProvider.select((s) => s.currentWeekMondayIso),
    );
    final selectedDateIso = ref.watch(
      mealModuleNotifierProvider.select((s) => s.selectedDateIso),
    );
    final planServings = ref.watch(
      mealModuleNotifierProvider.select((s) => s.planServings),
    );
    final mealNotifier = ref.read(mealModuleNotifierProvider.notifier);

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, state, _) {
        final filteredItems = state.itemsForZone(_selectedZone);
        final rescueItems = state.rescueCandidateItems;

        return Stack(
          children: [
            RefreshIndicator(
              color: context.accentPrimary,
              onRefresh: KilerService.instance.loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                children: [
                  PantryHeaderCard(
                    totalCount: state.pantryItems.length,
                    avgHealthScore: state.averageHealthScore,
                    expiringCount: rescueItems.length,
                    onOpenRecipes: widget.onOpenRecipesTab,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Pazar ve kasap barkodsuz sepet ekle',
                          child: PantryQuickEntryPill(
                            icon: Icons.storefront_rounded,
                            label: 'Pazar / Ev',
                            bgColor: context.pastelSageTint,
                            fgColor: context.accentPrimary,
                            onTap: () => QuickIngredientAddSheet.show(
                              context,
                              onBatchAdd: KilerService.instance.addBatchDraftItems,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Paketli ürün barkodu tara',
                          child: PantryQuickEntryPill(
                            icon: Icons.qr_code_scanner_rounded,
                            label: 'Barkod',
                            bgColor: context.pastelSkyTint,
                            fgColor: context.accentSky,
                            onTap: widget.onOpenScannerTab,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Market fişi fotoğrafı ile toplu ürün tara',
                          child: PantryQuickEntryPill(
                            icon: Icons.receipt_long_rounded,
                            label: 'Fiş OCR',
                            bgColor: context.pastelLavenderTint,
                            fgColor: context.accentLavender,
                            onTap: () => showReceiptSourcePickerSheet(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (rescueItems.isNotEmpty) ...[
                    PantryWasteRescueCard(
                      rescueItems: rescueItems,
                      rescueRecipes: wasteRescueMatches,
                      onOpenRecipesTab: widget.onOpenRecipesTab,
                      onOpenRecipe: (match) => KitchenPromptActions.openRecipeDetail(
                        context: context,
                        notifier: mealNotifier,
                        match: match,
                        weekMondayIso: currentWeekMondayIso,
                        selectedDateIso: selectedDateIso,
                        planServings: planServings,
                      ),
                      onAddRecipeToPlan: (match) =>
                          KitchenPromptActions.openAddRecipeToPlanSheet(
                        context: context,
                        notifier: mealNotifier,
                        recipe: match.recipe,
                        weekMondayIso: currentWeekMondayIso,
                        selectedDateIso: selectedDateIso,
                        planServings: planServings,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        StorageZoneFilterPill(
                          label: 'Tümü (${state.pantryItems.length})',
                          selected: _selectedZone == null,
                          onTap: () => setState(() => _selectedZone = null),
                        ),
                        ...StorageZone.values.map((zone) {
                          final count = state.itemsForZone(zone).length;
                          final shortName = _shortZoneLabel(zone);
                          final label =
                              count > 0 ? '$shortName · $count' : shortName;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: StorageZoneFilterPill(
                              label: label,
                              selected: _selectedZone == zone,
                              onTap: () => setState(() => _selectedZone = zone),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (state.isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 44),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: context.accentPrimary,
                        ),
                      ),
                    )
                  else if (filteredItems.isEmpty)
                    EmptyPantryCard(
                      onAddTap: () => QuickIngredientAddSheet.show(
                        context,
                        onBatchAdd: KilerService.instance.addBatchDraftItems,
                      ),
                    )
                  else
                    ...filteredItems.map(
                      (item) => PantryItemCard(
                        item: item,
                        showZoneLabel: _selectedZone == null,
                      ),
                    ),
                ],
              ),
            ),
            if (activePrompts.isNotEmpty)
              Positioned(
                right: 16,
                bottom: 16,
                child: KitchenDailyAssistantFab(
                  prompts: activePrompts,
                  onAddPromptMissingToShopping: (p) =>
                      KitchenPromptActions.addMissingToShopping(
                    context,
                    mealNotifier,
                    p,
                  ),
                  onBoughtPromptMissingToPantry: (p) =>
                      KitchenPromptActions.boughtMissingToPantry(
                    context,
                    mealNotifier,
                    p,
                  ),
                  onSnoozePromptMissing: (p) =>
                      KitchenPromptActions.snoozeMissing(context, mealNotifier, p),
                  onConfirmPromptCooked: (p) =>
                      KitchenPromptActions.confirmPlannedCooked(
                    context,
                    mealNotifier,
                    p,
                  ),
                  onPostponePromptPlanned: (p) =>
                      KitchenPromptActions.postponePlanned(
                    context,
                    mealNotifier,
                    p,
                  ),
                  onSkipPromptPlanned: (p) => KitchenPromptActions.skipPlanned(
                    context,
                    mealNotifier,
                    p,
                  ),
                  onOpenUnplannedPrompt: (p) =>
                      KitchenPromptActions.openUnplannedCheckIn(
                    context,
                    mealNotifier,
                    dateIso: p.planDate,
                    slot: p.mealSlot,
                    pantryItems: state.pantryItems,
                    suggestedItems: p.suggestedPantryItems,
                  ),
                  onSkipUnplannedPrompt: (p) =>
                      KitchenPromptActions.skipUnplanned(
                    context,
                    mealNotifier,
                    p,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
