import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../recipes/providers/recipe_providers.dart';
import '../../recipes/presentation/kitchen_prompt_actions.dart';
import '../../recipes/presentation/widgets/kitchen_checkin_sheets.dart';
import '../../recipes/presentation/widgets/pantry_waste_rescue_card.dart';
import '../domain/kiler_models.dart';
import '../domain/kiler_service.dart';
import 'widgets/fridge_photo_scan_sheet.dart';
import 'widgets/monthly_savings_card.dart';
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

  @override
  Widget build(BuildContext context) {
    final activePrompts = ref.watch(
      mealModuleNotifierProvider.select((s) => s.activePrompts),
    );
    final mealNotifier = ref.read(mealModuleNotifierProvider.notifier);

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, state, _) {
        return Stack(
          children: [
            _PantryScrollContent(
              state: state,
              selectedZone: _selectedZone,
              onSelectZone: (zone) => setState(() => _selectedZone = zone),
              onOpenRecipesTab: widget.onOpenRecipesTab,
              onOpenScannerTab: widget.onOpenScannerTab,
            ),
            if (activePrompts.isNotEmpty)
              Positioned(
                right: 16,
                bottom: 16,
                child: _PantryPromptFab(
                  activePrompts: activePrompts,
                  pantryItems: state.pantryItems,
                  mealNotifier: mealNotifier,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PantryScrollContent extends ConsumerWidget {
  final KilerState state;
  final StorageZone? selectedZone;
  final ValueChanged<StorageZone?> onSelectZone;
  final VoidCallback onOpenRecipesTab;
  final VoidCallback onOpenScannerTab;

  const _PantryScrollContent({
    required this.state,
    required this.selectedZone,
    required this.onSelectZone,
    required this.onOpenRecipesTab,
    required this.onOpenScannerTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final filteredItems = state.itemsForZone(selectedZone);
    final rescueItems = state.rescueCandidateItems;

    return RefreshIndicator(
      color: context.accentPrimary,
      onRefresh: KilerService.instance.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        children: [
          PantryHeaderCard(
            totalCount: state.pantryItems.length,
            avgHealthScore: state.averageHealthScore,
            expiringCount: rescueItems.length,
            onOpenRecipes: onOpenRecipesTab,
          ),
          const SizedBox(height: 12),
          _PantryQuickEntryRow(onOpenScannerTab: onOpenScannerTab),
          const SizedBox(height: 12),
          if (rescueItems.isNotEmpty) ...[
            PantryWasteRescueCard(
              rescueItems: rescueItems,
              rescueRecipes: wasteRescueMatches,
              onOpenRecipesTab: onOpenRecipesTab,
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
          const MonthlySavingsCard(),
          const SizedBox(height: 12),
          _ZoneFilterBar(
            state: state,
            selectedZone: selectedZone,
            onSelectZone: onSelectZone,
          ),
          const SizedBox(height: 12),
          _PantryItemsBody(
            isLoading: state.isLoading,
            filteredItems: filteredItems,
            showZoneLabel: selectedZone == null,
          ),
        ],
      ),
    );
  }
}

class _PantryQuickEntryRow extends StatelessWidget {
  final VoidCallback onOpenScannerTab;

  const _PantryQuickEntryRow({required this.onOpenScannerTab});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
                  onTap: onOpenScannerTab,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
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
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Buzdolabı fotoğrafından çoklu ürün tanı',
                child: PantryQuickEntryPill(
                  icon: Icons.kitchen_rounded,
                  label: 'Dolap Foto ✨',
                  bgColor: context.pastelPeachTint,
                  fgColor: context.accentWarm,
                  onTap: () => FridgePhotoScanSheet.show(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ZoneFilterBar extends StatelessWidget {
  final KilerState state;
  final StorageZone? selectedZone;
  final ValueChanged<StorageZone?> onSelectZone;

  const _ZoneFilterBar({
    required this.state,
    required this.selectedZone,
    required this.onSelectZone,
  });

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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          StorageZoneFilterPill(
            label: 'Tümü (${state.pantryItems.length})',
            selected: selectedZone == null,
            onTap: () => onSelectZone(null),
          ),
          ...StorageZone.values.map((zone) {
            final count = state.itemsForZone(zone).length;
            final shortName = _shortZoneLabel(zone);
            final label = count > 0 ? '$shortName · $count' : shortName;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: StorageZoneFilterPill(
                label: label,
                selected: selectedZone == zone,
                onTap: () => onSelectZone(zone),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PantryItemsBody extends StatelessWidget {
  final bool isLoading;
  final List<PantryItem> filteredItems;
  final bool showZoneLabel;

  const _PantryItemsBody({
    required this.isLoading,
    required this.filteredItems,
    required this.showZoneLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 44),
        child: Center(
          child: CircularProgressIndicator(color: context.accentPrimary),
        ),
      );
    }
    if (filteredItems.isEmpty) {
      return EmptyPantryCard(
        onAddTap: () => QuickIngredientAddSheet.show(
          context,
          onBatchAdd: KilerService.instance.addBatchDraftItems,
        ),
      );
    }
    return Column(
      children: filteredItems
          .map(
            (item) => PantryItemCard(item: item, showZoneLabel: showZoneLabel),
          )
          .toList(),
    );
  }
}

class _PantryPromptFab extends StatelessWidget {
  final List<dynamic> activePrompts;
  final List<PantryItem> pantryItems;
  final MealModuleNotifier mealNotifier;

  const _PantryPromptFab({
    required this.activePrompts,
    required this.pantryItems,
    required this.mealNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return KitchenDailyAssistantFab(
      prompts: activePrompts.cast(),
      onAddPromptMissingToShopping: (p) =>
          KitchenPromptActions.addMissingToShopping(context, mealNotifier, p),
      onBoughtPromptMissingToPantry: (p) =>
          KitchenPromptActions.boughtMissingToPantry(context, mealNotifier, p),
      onSnoozePromptMissing: (p) =>
          KitchenPromptActions.snoozeMissing(context, mealNotifier, p),
      onConfirmPromptCooked: (p) =>
          KitchenPromptActions.confirmPlannedCooked(context, mealNotifier, p),
      onPostponePromptPlanned: (p) =>
          KitchenPromptActions.postponePlanned(context, mealNotifier, p),
      onSkipPromptPlanned: (p) =>
          KitchenPromptActions.skipPlanned(context, mealNotifier, p),
      onOpenUnplannedPrompt: (p) => KitchenPromptActions.openUnplannedCheckIn(
        context,
        mealNotifier,
        dateIso: p.planDate,
        slot: p.mealSlot,
        pantryItems: pantryItems,
        suggestedItems: p.suggestedPantryItems,
      ),
      onSkipUnplannedPrompt: (p) =>
          KitchenPromptActions.skipUnplanned(context, mealNotifier, p),
    );
  }
}
