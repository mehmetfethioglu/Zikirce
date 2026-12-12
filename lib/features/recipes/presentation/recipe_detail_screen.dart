import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../kiler/domain/kiler_service.dart';
import '../domain/cooking_timer_parser.dart';
import '../domain/recipe_models.dart';
import 'cooking_mode_screen.dart';
import 'widgets/recipe_detail_body_sliver.dart';
import 'widgets/recipe_detail_steps_and_footer.dart';

/// Clean, breathable full-page recipe detail view with non-intrusive inline ad support.
class RecipeDetailScreen extends StatefulWidget {
  final EvaluatedRecipeMatch match;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onAddToMealPlan;
  final ValueChanged<int>? onRecipeCooked;
  final VoidCallback? onDeleteCustom;
  final VoidCallback? onPickCustomPhoto;
  final VoidCallback? onRemoveCustomPhoto;

  const RecipeDetailScreen({
    super.key,
    required this.match,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onAddToMealPlan,
    this.onRecipeCooked,
    this.onDeleteCustom,
    this.onPickCustomPhoto,
    this.onRemoveCustomPhoto,
  });

  static Future<void> open(
    BuildContext context,
    EvaluatedRecipeMatch match, {
    bool isFavorite = false,
    VoidCallback? onToggleFavorite,
    VoidCallback? onAddToMealPlan,
    ValueChanged<int>? onRecipeCooked,
    VoidCallback? onDeleteCustom,
    VoidCallback? onPickCustomPhoto,
    VoidCallback? onRemoveCustomPhoto,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RecipeDetailScreen(
          match: match,
          isFavorite: isFavorite,
          onToggleFavorite: onToggleFavorite,
          onAddToMealPlan: onAddToMealPlan,
          onRecipeCooked: onRecipeCooked,
          onDeleteCustom: onDeleteCustom,
          onPickCustomPhoto: onPickCustomPhoto,
          onRemoveCustomPhoto: onRemoveCustomPhoto,
        ),
      ),
    );
  }

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  static const List<int> _portionPresets = [1, 2, 4, 6, 8];

  late int _servings;
  late bool _isFavorite;
  bool _cookedCompleted = false;
  bool _missingAdded = false;
  final Set<int> _completedSteps = {};

  Timer? _stepTimer;
  int? _activeTimerStepIndex;
  int _remainingSeconds = 0;
  bool _isTimerPaused = false;

  @override
  void initState() {
    super.initState();
    final base = widget.match.recipe.defaultServings;
    _servings = base > 0 ? base : 2;
    _isFavorite = widget.isFavorite || widget.match.isFavorite;
  }

  @override
  void didUpdateWidget(covariant RecipeDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _isFavorite = widget.isFavorite;
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _stepTimer = null;
    super.dispose();
  }

  int? _extractMinutes(String stepText) {
    final duration = CookingTimerParser.extractPrimaryDuration(stepText);
    if (duration == null || duration.inSeconds < 60) return null;
    final mins = duration.inMinutes;
    return mins > 0 ? mins : null;
  }

  void _openCookingMode() {
    CookingModeScreen.open(
      context,
      recipe: widget.match.recipe,
      servings: _servings,
      initialCompletedSteps: _completedSteps,
      onCompletedStepsChanged: (updated) {
        if (!mounted) return;
        setState(() {
          _completedSteps
            ..clear()
            ..addAll(updated);
        });
      },
    );
  }

  void _startStepTimer(int stepIndex, int minutes) {
    _stepTimer?.cancel();
    setState(() {
      _activeTimerStepIndex = stepIndex;
      _remainingSeconds = minutes * 60;
      _isTimerPaused = false;
    });
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_isTimerPaused) return;
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _activeTimerStepIndex = null;
          _isTimerPaused = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⏰ Adım ${stepIndex + 1} süresi tamamlandı!'),
            backgroundColor: AppColors.primaryEmerald,
          ),
        );
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  void _togglePauseTimer() => setState(() => _isTimerPaused = !_isTimerPaused);

  void _cancelStepTimer() {
    _stepTimer?.cancel();
    _stepTimer = null;
    setState(() {
      _activeTimerStepIndex = null;
      _remainingSeconds = 0;
      _isTimerPaused = false;
    });
  }

  void _handleToggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    widget.onToggleFavorite?.call();
  }

  void _toggleStepCompleted(int index) {
    setState(() {
      if (_completedSteps.contains(index)) {
        _completedSteps.remove(index);
      } else {
        _completedSteps.add(index);
      }
    });
  }

  Future<void> _handleCookRecipe() async {
    final usedTags = <String>[
      ...widget.match.matchedRequiredTags,
      ...widget.match.matchedOptionalTags,
    ];
    final result = await KilerService.instance.consumeRecipeIngredients(
      usedTags,
      widget.match.recipe.title,
    );
    if (!mounted) return;
    setState(() => _cookedCompleted = true);
    widget.onRecipeCooked?.call(_servings);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '👨‍🍳 Afiyet olsun! ${result.updatedCount} malzemenin miktarı güncellendi, biten ${result.finishedCount} malzeme Alışveriş Listesine aktarıldı.',
        ),
        backgroundColor: AppColors.primaryEmerald,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _handleAddMissingToShopping() async {
    final count = await KilerService.instance.addMissingRecipeIngredientsToShopping(
      widget.match.missingRequiredTags,
      widget.match.recipe.title,
    );
    if (!mounted) return;
    setState(() => _missingAdded = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🛒 Eksik $count malzeme Akıllı Alışveriş Listenize eklendi!'),
        backgroundColor: AppColors.primaryMint,
      ),
    );
  }

  Future<void> _confirmDeleteCustom() async {
    final deleteCallback = widget.onDeleteCustom;
    if (deleteCallback == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Özel Tarifi Sil'),
        content: Text('"${widget.match.recipe.title}" tarifini silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerRed),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop();
    deleteCallback();
  }

  void _handleMenuAction(RecipeMenuAction action) {
    switch (action) {
      case RecipeMenuAction.pickPhoto:
        widget.onPickCustomPhoto?.call();
      case RecipeMenuAction.removePhoto:
        widget.onRemoveCustomPhoto?.call();
      case RecipeMenuAction.deleteCustom:
        _confirmDeleteCustom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.match.recipe;
    final hasCustomPhoto = recipe.localImagePath?.trim().isNotEmpty ?? false;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          RecipeHeroSliverAppBar(
            recipe: recipe,
            isFavorite: _isFavorite,
            hasCustomPhoto: hasCustomPhoto,
            onToggleFavorite: widget.onToggleFavorite != null ? _handleToggleFavorite : null,
            onMenuAction: _handleMenuAction,
            hasPickPhoto: widget.onPickCustomPhoto != null,
            hasRemovePhoto: hasCustomPhoto && widget.onRemoveCustomPhoto != null,
            hasDeleteCustom: recipe.isCustom && widget.onDeleteCustom != null,
          ),
          RecipeDetailBodySliver(
            match: widget.match,
            servings: _servings,
            presets: _portionPresets,
            hasCustomPhoto: hasCustomPhoto,
            missingAdded: _missingAdded,
            completedSteps: _completedSteps,
            activeTimerStepIndex: _activeTimerStepIndex,
            isTimerPaused: _isTimerPaused,
            remainingSeconds: _remainingSeconds,
            extractMinutes: _extractMinutes,
            onSelectServings: (val) => setState(() => _servings = val),
            onAddMissingToShopping: _handleAddMissingToShopping,
            onToggleStepCompleted: _toggleStepCompleted,
            onStartTimer: _startStepTimer,
            onTogglePauseTimer: _togglePauseTimer,
            onCancelTimer: _cancelStepTimer,
            onOpenCookingMode: _openCookingMode,
          ),
        ],
      ),
      bottomNavigationBar: RecipeDetailStickyActionBar(
        cookedCompleted: _cookedCompleted,
        servings: _servings,
        onCook: _handleCookRecipe,
        onAddToMealPlan: widget.onAddToMealPlan,
      ),
    );
  }
}
