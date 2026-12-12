import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../domain/cooking_timer_parser.dart';
import '../domain/recipe_models.dart';
import 'widgets/cooking_mode_widgets.dart';

/// Hands-free full-screen step-by-step cooking mode with built-in countdown timer.
class CookingModeScreen extends StatefulWidget {
  final KilerRecipe recipe;
  final int servings;
  final Set<int> initialCompletedSteps;
  final ValueChanged<Set<int>>? onCompletedStepsChanged;

  const CookingModeScreen({
    super.key,
    required this.recipe,
    required this.servings,
    this.initialCompletedSteps = const {},
    this.onCompletedStepsChanged,
  });

  static Future<void> open(
    BuildContext context, {
    required KilerRecipe recipe,
    required int servings,
    Set<int> initialCompletedSteps = const {},
    ValueChanged<Set<int>>? onCompletedStepsChanged,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CookingModeScreen(
          recipe: recipe,
          servings: servings,
          initialCompletedSteps: initialCompletedSteps,
          onCompletedStepsChanged: onCompletedStepsChanged,
        ),
      ),
    );
  }

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int _stepIndex = 0;
  late final Set<int> _completedSteps;
  Timer? _timer;
  Duration? _activeDuration;
  int _remainingSeconds = 0;
  bool _isRunning = false;
  bool _timerFinished = false;

  List<String> get _steps => widget.recipe.steps;

  @override
  void initState() {
    super.initState();
    _completedSteps = Set<int>.from(widget.initialCompletedSteps);
    _primeTimerForCurrentStep();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _primeTimerForCurrentStep() {
    if (_steps.isEmpty) return;
    final primary = CookingTimerParser.extractPrimaryDuration(_steps[_stepIndex]);
    _activeDuration = primary;
    _remainingSeconds = primary?.inSeconds ?? 0;
    _isRunning = false;
    _timerFinished = false;
  }

  void _selectPreset(Duration duration) {
    _timer?.cancel();
    setState(() {
      _activeDuration = duration;
      _remainingSeconds = duration.inSeconds;
      _timerFinished = false;
      _isRunning = true;
    });
    _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_isRunning) return;
      if (_remainingSeconds <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
          _timerFinished = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Süre doldu! Bir sonraki adıma geçebilirsin 🍲'),
            backgroundColor: AppColors.primaryEmerald,
          ),
        );
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  void _toggleRunPause() {
    if (_remainingSeconds <= 0 && _activeDuration != null) {
      _selectPreset(_activeDuration!);
      return;
    }
    if (_remainingSeconds <= 0) return;
    setState(() {
      _isRunning = !_isRunning;
      _timerFinished = false;
    });
    if (_isRunning) {
      _startTicker();
    } else {
      _timer?.cancel();
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _timerFinished = false;
      _remainingSeconds = _activeDuration?.inSeconds ?? 0;
    });
  }

  void _addOneMinute() {
    setState(() {
      _remainingSeconds += 60;
      _activeDuration ??= const Duration(minutes: 1);
      _timerFinished = false;
    });
  }

  void _goToStep(int nextIndex) {
    if (nextIndex < 0 || nextIndex >= _steps.length) return;
    _timer?.cancel();
    setState(() {
      _stepIndex = nextIndex;
      _primeTimerForCurrentStep();
    });
  }

  void _toggleCurrentStepComplete() {
    setState(() {
      if (_completedSteps.contains(_stepIndex)) {
        _completedSteps.remove(_stepIndex);
      } else {
        _completedSteps.add(_stepIndex);
      }
    });
    widget.onCompletedStepsChanged?.call(Set<int>.from(_completedSteps));
  }

  void _finishCooking() {
    setState(() => _completedSteps.add(_stepIndex));
    widget.onCompletedStepsChanged?.call(Set<int>.from(_completedSteps));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.recipe.title)),
        body: const Center(child: Text('Bu tarif için adım bilgisi bulunmuyor.')),
      );
    }

    final currentText = _steps[_stepIndex];
    final stepPresets = CookingTimerParser.extractAllDurations(currentText);
    final isLast = _stepIndex == _steps.length - 1;
    final progress = (_stepIndex + 1) / _steps.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.recipe.ingredients.isNotEmpty)
            TextButton.icon(
              onPressed: () => CookingModeIngredientsSheet.show(
                context,
                recipe: widget.recipe,
                servings: widget.servings,
              ),
              icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
              label: const Text('Malzemeler'),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: context.cardBorderColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryEmerald),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: CookingModeStepCard(
                  currentStepIndex: _stepIndex,
                  totalSteps: _steps.length,
                  stepText: currentText,
                  isCompleted: _completedSteps.contains(_stepIndex),
                  onToggleComplete: _toggleCurrentStepComplete,
                ),
              ),
              const SizedBox(height: 12),
              CookingModeTimerPanel(
                stepPresets: stepPresets,
                activeTotalDuration: _activeDuration,
                remainingSeconds: _remainingSeconds,
                isRunning: _isRunning,
                timerFinished: _timerFinished,
                onSelectPreset: _selectPreset,
                onToggleRunPause: _toggleRunPause,
                onReset: _resetTimer,
                onAddOneMinute: _addOneMinute,
              ),
              const SizedBox(height: 12),
              _CookingStepNavRow(
                canGoBack: _stepIndex > 0,
                isLastStep: isLast,
                onPrevious: () => _goToStep(_stepIndex - 1),
                onNext: () => isLast ? _finishCooking() : _goToStep(_stepIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CookingStepNavRow extends StatelessWidget {
  final bool canGoBack;
  final bool isLastStep;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _CookingStepNavRow({
    required this.canGoBack,
    required this.isLastStep,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: canGoBack ? onPrevious : null,
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Önceki Adım'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: Icon(isLastStep ? Icons.check_circle_rounded : Icons.arrow_forward_rounded),
            label: Text(isLastStep ? 'Pişirmeyi Bitir' : 'Sonraki Adım'),
          ),
        ),
      ],
    );
  }
}
