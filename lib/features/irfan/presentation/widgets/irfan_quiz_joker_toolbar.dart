import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_quiz_joker_and_advance.dart';

class IrfanQuizJokerToolbar extends ConsumerWidget {
  final bool canUseFiftyFifty;
  final bool canUseHint;
  final bool canUseSwap;

  const IrfanQuizJokerToolbar({
    super.key,
    required this.canUseFiftyFifty,
    required this.canUseHint,
    required this.canUseSwap,
  });

  Future<void> _openJokerPaymentSheet({
    required BuildContext context,
    required WidgetRef ref,
    required String title,
    required int goldCost,
    required int diamondCost,
    required Future<bool> Function(bool useDiamonds) onRedeem,
  }) async {
    HapticService.selectionClick();
    final isTr = context.l10n.isTurkish;
    final gold = ref.read(goldCountProvider).valueOrNull ?? 0;
    final diamonds = ref.read(diamondCountProvider).valueOrNull ?? 0;

    final choice = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => IrfanQuizJokerCurrencySheet(
        title: title,
        goldCost: goldCost,
        diamondCost: diamondCost,
        currentGold: gold,
        currentDiamonds: diamonds,
      ),
    );

    if (choice == null || !context.mounted) return;
    final ok = await onRedeem(choice);
    if (!context.mounted) return;
    if (ok) {
      HapticService.lightImpact();
    } else {
      showIrfanInsufficientBalanceNotice(context, isTr);
    }
  }

  Future<void> _useSwapJoker(
    BuildContext context,
    WidgetRef ref,
    bool isTr,
  ) async {
    HapticService.selectionClick();
    final ok = await ref
        .read(irfanQuizNotifierProvider.notifier)
        .useSwapQuestionJoker();
    if (!context.mounted) return;
    if (ok) {
      HapticService.lightImpact();
    } else {
      showIrfanInsufficientBalanceNotice(context, isTr);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canUseFiftyFifty && !canUseHint && !canUseSwap) {
      return const SizedBox.shrink();
    }
    final isTr = context.l10n.isTurkish;
    final notifier = ref.read(irfanQuizNotifierProvider.notifier);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (canUseFiftyFifty)
          _JokerActionChip(
            icon: Icons.filter_2_rounded,
            label: isTr ? '%50 Eleme' : '50/50',
            costLabel:
                '${IrfanEconomyConfig.fiftyFiftyGoldCost}🪙 / ${IrfanEconomyConfig.fiftyFiftyDiamondCost}💎',
            onTap: () => _openJokerPaymentSheet(
              context: context,
              ref: ref,
              title: isTr ? '%50 Şık Eleme Jokeri' : '50/50 Elimination Joker',
              goldCost: IrfanEconomyConfig.fiftyFiftyGoldCost,
              diamondCost: IrfanEconomyConfig.fiftyFiftyDiamondCost,
              onRedeem: (useDiamonds) =>
                  notifier.useFiftyFiftyJoker(useDiamonds: useDiamonds),
            ),
          ),
        if (canUseHint)
          _JokerActionChip(
            icon: Icons.lightbulb_outline_rounded,
            label: isTr ? 'İpucu Aç' : 'Hint',
            costLabel:
                '${IrfanEconomyConfig.hintGoldCost}🪙 / ${IrfanEconomyConfig.hintDiamondCost}💎',
            onTap: () => _openJokerPaymentSheet(
              context: context,
              ref: ref,
              title: isTr ? 'İrfan İpucu Jokeri' : 'Wisdom Hint Joker',
              goldCost: IrfanEconomyConfig.hintGoldCost,
              diamondCost: IrfanEconomyConfig.hintDiamondCost,
              onRedeem: (useDiamonds) =>
                  notifier.useHintJoker(useDiamonds: useDiamonds),
            ),
          ),
        if (canUseSwap)
          _JokerActionChip(
            icon: Icons.autorenew_rounded,
            label: isTr ? 'Soru Değiştir' : 'Swap',
            costLabel: '${IrfanEconomyConfig.swapOrShieldDiamondCost}💎',
            onTap: () => _useSwapJoker(context, ref, isTr),
          ),
      ],
    );
  }
}

class _JokerActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String costLabel;
  final VoidCallback onTap;

  const _JokerActionChip({
    required this.icon,
    required this.label,
    required this.costLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: colors.accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                costLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
