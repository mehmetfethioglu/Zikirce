import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../../kiler/domain/kiler_service.dart';
import '../../../recipes/domain/recipe_recommendation_engine.dart';
import 'starter_pantry_preview_widgets.dart';

/// Interactive 30-second starter pantry setup slide with live recipe match preview.
class InteractiveStarterPantrySlide extends StatefulWidget {
  final List<QuickIngredientTemplate>? starterTemplates;
  final Future<int> Function(List<DraftPantryAddition> drafts)? onSaveDrafts;

  const InteractiveStarterPantrySlide({
    super.key,
    this.starterTemplates,
    this.onSaveDrafts,
  });

  @override
  State<InteractiveStarterPantrySlide> createState() =>
      _InteractiveStarterPantrySlideState();
}

class _InteractiveStarterPantrySlideState
    extends State<InteractiveStarterPantrySlide> {
  static const Set<String> _defaultPreselectedTags = {
    'sogan',
    'domates',
    'yumurta',
    'yogurt',
    'zeytinyagi',
  };

  late final List<QuickIngredientTemplate> _templates;
  late final Set<String> _selectedTags;
  bool _isSaving = false;
  int _savedCount = 0;

  @override
  void initState() {
    super.initState();
    _templates =
        widget.starterTemplates ?? MarketSourceRegistry.starterHomeTemplates();
    final available = _templates.map((t) => t.tag).toSet();
    _selectedTags = _defaultPreselectedTags.intersection(available);
    if (_selectedTags.isEmpty && _templates.isNotEmpty) {
      _selectedTags.addAll(_templates.take(4).map((t) => t.tag));
    }
  }

  ({int readyCount, List<String> previewTitles}) _computeLivePreview() {
    if (_selectedTags.isEmpty) {
      return (readyCount: 0, previewTitles: const []);
    }
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final List<PantryItem> previewItems = _templates
        .where((t) => _selectedTags.contains(t.tag))
        .map(
          (t) => DraftPantryAddition.fromTemplate(
            t,
            sourceChannel: UnbarcodedSourceChannel.temelEvPaketi,
          ).toPantryItem(nowMs: nowMs),
        )
        .toList();

    final matches = RecipeRecommendationEngine.evaluateAll(
      pantryItems: previewItems,
      filter: RecipeFilterTab.all,
      prioritizeByTimeOfDay: false,
    );
    final ready = matches.where((m) => m.isReadyToCook).toList();
    final pool = ready.isNotEmpty
        ? ready
        : matches.where((m) => m.isAlmostReady).toList();
    return (
      readyCount: ready.length,
      previewTitles: pool.take(3).map((m) => m.recipe.title).toList(),
    );
  }

  void _toggleTag(String tag) {
    setState(() {
      _savedCount = 0;
      if (!_selectedTags.remove(tag)) _selectedTags.add(tag);
    });
  }

  Future<void> _saveSelected() async {
    if (_selectedTags.isEmpty || _isSaving) return;
    setState(() => _isSaving = true);
    final drafts = _templates
        .where((t) => _selectedTags.contains(t.tag))
        .map(
          (t) => DraftPantryAddition.fromTemplate(
            t,
            sourceChannel: UnbarcodedSourceChannel.temelEvPaketi,
          ),
        )
        .toList();

    final saver = widget.onSaveDrafts ?? KilerService.instance.addBatchDraftItems;
    final int inserted = await saver(drafts);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _savedCount = inserted > 0 ? inserted : drafts.length;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✓ $_savedCount ürün kilerine eklendi!'),
        backgroundColor: AppColors.primaryEmerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _computeLivePreview();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StarterSlideBadgePill(
            text: '2 / 5 · 30 Saniyede İlk Kiler',
            color: AppColors.primaryMint,
          ),
          const SizedBox(height: 14),
          Text(
            'Evinde Şu An Hangileri Var?',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dokunup seç; elindeki malzemelerle bu akşam yapabileceğin tarifleri anında görelim.',
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          StarterLiveRecipePreviewCard(
            selectedCount: _selectedTags.length,
            readyCount: preview.readyCount,
            previewTitles: preview.previewTitles,
          ),
          const SizedBox(height: 12),
          _StarterSelectionHeader(
            selectedCount: _selectedTags.length,
            onSelectAll: () => setState(() {
              _savedCount = 0;
              _selectedTags
                ..clear()
                ..addAll(_templates.map((t) => t.tag));
            }),
            onClear: () => setState(() {
              _savedCount = 0;
              _selectedTags.clear();
            }),
          ),
          StarterStaplesChipWrap(
            templates: _templates,
            selectedTags: _selectedTags,
            onToggleTag: _toggleTag,
          ),
          const SizedBox(height: 16),
          _StarterSaveButton(
            selectedCount: _selectedTags.length,
            savedCount: _savedCount,
            isSaving: _isSaving,
            onPressed: _saveSelected,
          ),
        ],
      ),
    );
  }
}

class _StarterSelectionHeader extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onSelectAll;
  final VoidCallback onClear;

  const _StarterSelectionHeader({
    required this.selectedCount,
    required this.onSelectAll,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Temel Mutfak Ürünleri ($selectedCount)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 6),
        TextButton(
          onPressed: onSelectAll,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Hepsini Seç'),
        ),
        TextButton(
          onPressed: onClear,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Temizle'),
        ),
      ],
    );
  }
}

class _StarterSaveButton extends StatelessWidget {
  final int selectedCount;
  final int savedCount;
  final bool isSaving;
  final VoidCallback onPressed;

  const _StarterSaveButton({
    required this.selectedCount,
    required this.savedCount,
    required this.isSaving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: (selectedCount == 0 || isSaving) ? null : onPressed,
        icon: Icon(
          savedCount > 0 ? Icons.check_circle_rounded : Icons.kitchen_rounded,
          size: 18,
        ),
        label: Text(
          savedCount > 0
              ? '✓ $savedCount ürün kilerine eklendi!'
              : 'Seçilen $selectedCount Ürünü Kilere Ekle',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryEmerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
