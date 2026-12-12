import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'kitchen_prompt_card.dart';

/// Pure-prop daily assistant banner rendering the highest-priority prompt first
/// with an expand/collapse toggle when multiple prompts are active.
class KitchenDailyAssistantBanner extends StatefulWidget {
  final List<KitchenDailyPrompt> prompts;
  final ValueChanged<KitchenDailyPrompt>? onAddPromptMissingToShopping;
  final ValueChanged<KitchenDailyPrompt>? onBoughtPromptMissingToPantry;
  final ValueChanged<KitchenDailyPrompt>? onSnoozePromptMissing;
  final ValueChanged<KitchenDailyPrompt>? onConfirmPromptCooked;
  final ValueChanged<KitchenDailyPrompt>? onPostponePromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipPromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onOpenUnplannedPrompt;
  final ValueChanged<KitchenDailyPrompt>? onSkipUnplannedPrompt;

  const KitchenDailyAssistantBanner({
    super.key,
    required this.prompts,
    this.onAddPromptMissingToShopping,
    this.onBoughtPromptMissingToPantry,
    this.onSnoozePromptMissing,
    this.onConfirmPromptCooked,
    this.onPostponePromptPlanned,
    this.onSkipPromptPlanned,
    this.onOpenUnplannedPrompt,
    this.onSkipUnplannedPrompt,
  });

  @override
  State<KitchenDailyAssistantBanner> createState() =>
      _KitchenDailyAssistantBannerState();
}

class _KitchenDailyAssistantBannerState
    extends State<KitchenDailyAssistantBanner> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    if (widget.prompts.isEmpty) return const SizedBox.shrink();

    final visiblePrompts =
        _showAll ? widget.prompts : [widget.prompts.first];
    final extraCount = widget.prompts.length - 1;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BioMinimalUi.cardDecoration(
        context,
        accentBorder: AppColors.primaryEmerald.withValues(alpha: 0.4),
        radius: 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BannerHeader(promptCount: widget.prompts.length),
          const SizedBox(height: 8),
          ...visiblePrompts.asMap().entries.map((entry) {
            final isLast = entry.key == visiblePrompts.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
              child: KitchenPromptCard(
                prompt: entry.value,
                onAddMissingToShopping: widget.onAddPromptMissingToShopping,
                onBoughtMissingToPantry: widget.onBoughtPromptMissingToPantry,
                onSnoozeMissing: widget.onSnoozePromptMissing,
                onConfirmCooked: widget.onConfirmPromptCooked,
                onPostponePlanned: widget.onPostponePromptPlanned,
                onSkipPlanned: widget.onSkipPromptPlanned,
                onOpenUnplanned: widget.onOpenUnplannedPrompt,
                onSkipUnplanned: widget.onSkipUnplannedPrompt,
              ),
            );
          }),
          if (extraCount > 0) ...[
            const SizedBox(height: 4),
            _BannerToggleButton(
              showAll: _showAll,
              extraCount: extraCount,
              onToggle: () => setState(() => _showAll = !_showAll),
            ),
          ],
        ],
      ),
    );
  }
}

class _BannerHeader extends StatelessWidget {
  final int promptCount;

  const _BannerHeader({required this.promptCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('👨‍🍳', style: TextStyle(fontSize: 17)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Günlük Mutfak Asistanı',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primaryEmerald.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$promptCount Yoklama',
            style: const TextStyle(
              color: AppColors.primaryEmerald,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerToggleButton extends StatelessWidget {
  final bool showAll;
  final int extraCount;
  final VoidCallback onToggle;

  const _BannerToggleButton({
    required this.showAll,
    required this.extraCount,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: onToggle,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryEmerald,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(
          showAll ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          size: 16,
        ),
        label: Text(
          showAll ? 'Daha az göster' : 'Diğer $extraCount bildirimi göster',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
