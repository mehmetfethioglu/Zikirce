import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'gold_diamond_exchange_shared.dart';

class GoldToDiamondExchangeTab extends StatelessWidget {
  final int goldCount;
  final int diamondsToBuy;
  final int maxPossibleDiamonds;
  final bool isProcessing;
  final ValueChanged<int> onSelectPack;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onConfirm;

  const GoldToDiamondExchangeTab({
    super.key,
    required this.goldCount,
    required this.diamondsToBuy,
    required this.maxPossibleDiamonds,
    required this.isProcessing,
    required this.onSelectPack,
    required this.onDecrement,
    required this.onIncrement,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final requiredGold = diamondsToBuy * 5;
    final canAfford = goldCount >= requiredGold && requiredGold > 0;
    final allAmount = maxPossibleDiamonds > 0 ? maxPossibleDiamonds : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.translate('Exchange_QuickPacks'),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ExchangeQuickPackChip(
              label: '1 💎',
              amount: 1,
              cost: 5,
              currencySymbol: '🪙',
              isSelected: diamondsToBuy == 1,
              maxPossible: maxPossibleDiamonds,
              isGoldTab: true,
              onTap: () => onSelectPack(1),
            ),
            const SizedBox(width: 6),
            ExchangeQuickPackChip(
              label: '5 💎',
              amount: 5,
              cost: 25,
              currencySymbol: '🪙',
              isSelected: diamondsToBuy == 5,
              maxPossible: maxPossibleDiamonds,
              isGoldTab: true,
              onTap: () => onSelectPack(5),
            ),
            const SizedBox(width: 6),
            ExchangeQuickPackChip(
              label: '10 💎',
              amount: 10,
              cost: 50,
              currencySymbol: '🪙',
              isSelected: diamondsToBuy == 10,
              maxPossible: maxPossibleDiamonds,
              isGoldTab: true,
              onTap: () => onSelectPack(10),
            ),
            const SizedBox(width: 6),
            ExchangeQuickPackChip(
              label: l10n.translate('Exchange_PackAll'),
              amount: allAmount,
              cost: allAmount * 5,
              currencySymbol: '🪙',
              isSelected:
                  maxPossibleDiamonds > 0 && diamondsToBuy == maxPossibleDiamonds,
              maxPossible: maxPossibleDiamonds,
              isGoldTab: true,
              onTap: () => onSelectPack(allAmount),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ExchangeAmountStepper(
          title: l10n.translate('Exchange_AmountToConvert'),
          amount: diamondsToBuy,
          symbol: '💎',
          onDecrement: diamondsToBuy > 1 ? onDecrement : null,
          onIncrement: diamondsToBuy < maxPossibleDiamonds ? onIncrement : null,
        ),
        const SizedBox(height: 14),
        ExchangeConfirmButton(
          enabled: canAfford && !isProcessing,
          isProcessing: isProcessing,
          activeColor: const Color(0xFF0284C7),
          emoji: '💎',
          label: canAfford
              ? '$requiredGold 🪙 ➔ +$diamondsToBuy 💎 Dönüştür'
              : (l10n.isTurkish ? 'Yetersiz Altın' : 'Insufficient Gold'),
          onPressed: onConfirm,
        ),
      ],
    );
  }
}

class DiamondToShieldExchangeTab extends StatelessWidget {
  final int diamondsCount;
  final int shieldsToBuy;
  final int maxPossibleShields;
  final bool isProcessing;
  final ValueChanged<int> onSelectPack;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onConfirm;

  const DiamondToShieldExchangeTab({
    super.key,
    required this.diamondsCount,
    required this.shieldsToBuy,
    required this.maxPossibleShields,
    required this.isProcessing,
    required this.onSelectPack,
    required this.onDecrement,
    required this.onIncrement,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final requiredDiamonds = shieldsToBuy * 5;
    final canAfford = diamondsCount >= requiredDiamonds && requiredDiamonds > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.isTurkish ? 'Hızlı Kalkan Paketleri' : 'Quick Shield Packs',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final amount in const <int>[1, 2, 3, 5]) ...[
              if (amount > 1) const SizedBox(width: 6),
              ExchangeQuickPackChip(
                label: '$amount 🛡️',
                amount: amount,
                cost: amount * 5,
                currencySymbol: '💎',
                isSelected: shieldsToBuy == amount,
                maxPossible: maxPossibleShields,
                isGoldTab: false,
                onTap: () => onSelectPack(amount),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        ExchangeAmountStepper(
          title:
              l10n.isTurkish ? 'Alınacak Kalkan Sayısı' : 'Shields to Purchase',
          amount: shieldsToBuy,
          symbol: '🛡️',
          onDecrement: shieldsToBuy > 1 ? onDecrement : null,
          onIncrement: shieldsToBuy < maxPossibleShields ? onIncrement : null,
        ),
        const SizedBox(height: 14),
        ExchangeConfirmButton(
          enabled: canAfford && !isProcessing,
          isProcessing: isProcessing,
          activeColor: const Color(0xFF059669),
          emoji: '🛡️',
          label: canAfford
              ? '$requiredDiamonds 💎 ➔ +$shieldsToBuy 🛡️ Kalkan Al'
              : (l10n.isTurkish ? 'Yetersiz Elmas' : 'Insufficient Diamonds'),
          onPressed: onConfirm,
        ),
      ],
    );
  }
}
