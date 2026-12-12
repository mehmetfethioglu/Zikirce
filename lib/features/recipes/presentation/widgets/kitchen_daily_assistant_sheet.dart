import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'kitchen_prompt_card.dart';

/// Modal bottom sheet displaying active [KitchenDailyPrompt] cards reactively.
class KitchenDailyAssistantSheet extends StatefulWidget {
  final ValueNotifier<List<KitchenDailyPrompt>> promptsNotifier;
  final ValueChanged<KitchenDailyPrompt>? onAddPromptMissingToShopping;
  final ValueChanged<KitchenDailyPrompt>? onBoughtPromptMissingToPantry;
  final ValueChanged<KitchenDailyPrompt>? onSnoozePromptMissing;
  final ValueChanged<KitchenDailyPrompt>? onConfirmPromptCooked;
  final ValueChanged<KitchenDailyPrompt>? onPostponePromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipPromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onOpenUnplannedPrompt;
  final ValueChanged<KitchenDailyPrompt>? onSkipUnplannedPrompt;

  const KitchenDailyAssistantSheet({
    super.key,
    required this.promptsNotifier,
    required this.onAddPromptMissingToShopping,
    required this.onBoughtPromptMissingToPantry,
    required this.onSnoozePromptMissing,
    required this.onConfirmPromptCooked,
    required this.onPostponePromptPlanned,
    required this.onSkipPromptPlanned,
    required this.onOpenUnplannedPrompt,
    required this.onSkipUnplannedPrompt,
  });

  @override
  State<KitchenDailyAssistantSheet> createState() =>
      _KitchenDailyAssistantSheetState();
}

class _KitchenDailyAssistantSheetState
    extends State<KitchenDailyAssistantSheet> {
  bool _didAutoPop = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<KitchenDailyPrompt>>(
      valueListenable: widget.promptsNotifier,
      builder: (context, prompts, _) {
        if (prompts.isEmpty && !_didAutoPop) {
          _didAutoPop = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pop();
          });
        }

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: context.cardBorderColor),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AssistantSheetHeader(
                    promptCount: prompts.length,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: prompts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => KitchenPromptCard(
                        prompt: prompts[index],
                        onAddMissingToShopping:
                            widget.onAddPromptMissingToShopping,
                        onBoughtMissingToPantry:
                            widget.onBoughtPromptMissingToPantry,
                        onSnoozeMissing: widget.onSnoozePromptMissing,
                        onConfirmCooked: widget.onConfirmPromptCooked,
                        onPostponePlanned: widget.onPostponePromptPlanned,
                        onSkipPlanned: widget.onSkipPromptPlanned,
                        onOpenUnplanned: widget.onOpenUnplannedPrompt,
                        onSkipUnplanned: widget.onSkipUnplannedPrompt,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AssistantSheetHeader extends StatelessWidget {
  final int promptCount;
  final VoidCallback onClose;

  const _AssistantSheetHeader({
    required this.promptCount,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: context.textSecondaryColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primaryEmerald,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assistant_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Günlük Mutfak Asistanı',
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$promptCount aktif yoklama',
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Kapat',
              icon: Icon(
                Icons.close_rounded,
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
