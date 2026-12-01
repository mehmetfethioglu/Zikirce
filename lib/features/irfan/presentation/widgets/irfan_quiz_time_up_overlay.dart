import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/presentation/widgets/gold_diamond_exchange_sheet.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../domain/irfan_models.dart';
import '../../providers/irfan_providers.dart';
import 'irfan_quiz_joker_and_advance.dart';

class IrfanQuizTimeUpOverlay extends ConsumerWidget {
  const IrfanQuizTimeUpOverlay({super.key});

  Future<void> _extend(
    BuildContext context,
    WidgetRef ref, {
    required bool useDiamonds,
  }) async {
    HapticService.selectionClick();
    final ok = await ref
        .read(irfanQuizNotifierProvider.notifier)
        .extendSessionTime(useDiamonds: useDiamonds);
    if (!context.mounted) return;
    if (ok) {
      HapticService.lightImpact();
    } else {
      showIrfanInsufficientBalanceNotice(context, context.l10n.isTurkish);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final gold = ref.watch(goldCountProvider.select((v) => v.valueOrNull ?? 0));
    final diamonds =
        ref.watch(diamondCountProvider.select((v) => v.valueOrNull ?? 0));

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.56),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: colors.borderStroke),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('⏳', style: TextStyle(fontSize: 38)),
                const SizedBox(height: 10),
                Text(
                  isTr ? 'Kum Saati Doldu' : 'Hourglass Expired',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isTr
                      ? 'İlerlemeniz güvende. Oturuma +${IrfanEconomyConfig.timeExtensionSeconds} saniye ekleyerek devam edebilir veya mevcut sonuçla halkayı tamamlayabilirsiniz.'
                      : 'Your progress is saved. Add +${IrfanEconomyConfig.timeExtensionSeconds}s to continue, or conclude with your current score.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.42,
                    color: colors.secondaryTextAlt,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '🪙 $gold   •   💎 $diamonds',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 16),
                _TimeUpActionButtons(
                  canPayGold: gold >= IrfanEconomyConfig.timeExtensionGoldCost,
                  canPayDiamond:
                      diamonds >= IrfanEconomyConfig.timeExtensionDiamondCost,
                  isTr: isTr,
                  onExtendGold: () => _extend(context, ref, useDiamonds: false),
                  onExtendDiamond: () => _extend(context, ref, useDiamonds: true),
                  onFinishEarly: () {
                    HapticService.selectionClick();
                    ref
                        .read(irfanQuizNotifierProvider.notifier)
                        .finishSessionEarly();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeUpActionButtons extends StatelessWidget {
  final bool canPayGold;
  final bool canPayDiamond;
  final bool isTr;
  final VoidCallback onExtendGold;
  final VoidCallback onExtendDiamond;
  final VoidCallback onFinishEarly;

  const _TimeUpActionButtons({
    required this.canPayGold,
    required this.canPayDiamond,
    required this.isTr,
    required this.onExtendGold,
    required this.onExtendDiamond,
    required this.onFinishEarly,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: canPayGold ? onExtendGold : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  disabledBackgroundColor: colors.borderStroke,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '+${IrfanEconomyConfig.timeExtensionSeconds} sn • ${IrfanEconomyConfig.timeExtensionGoldCost} 🪙',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: canPayDiamond ? onExtendDiamond : null,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(
                    color: canPayDiamond ? colors.accent : colors.borderStroke,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  '+${IrfanEconomyConfig.timeExtensionSeconds} sn • ${IrfanEconomyConfig.timeExtensionDiamondCost} 💎',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: canPayDiamond
                        ? colors.primaryText
                        : colors.secondaryTextAlt,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => GoldDiamondExchangeSheet.show(context),
          child: Text(
            isTr ? 'Altın ➔ Elmas Dönüştür' : 'Convert Gold ➔ Diamond',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onFinishEarly,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: colors.borderStroke),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              isTr ? 'Halkayı Mevcut Sonuçla Bitir' : 'Finish Session Now',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
