import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/presentation/widgets/gold_diamond_exchange_sheet.dart';
import '../../providers/irfan_providers.dart';

void showIrfanInsufficientBalanceNotice(BuildContext context, bool isTr) {
  if (!context.mounted) return;
  final rootNavigator = Navigator.maybeOf(context, rootNavigator: true);
  HapticService.error();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        isTr
            ? 'Yeterli Altın veya Elmas bakiyesi bulunmuyor.'
            : 'Insufficient Gold or Diamond balance.',
      ),
      action: SnackBarAction(
        label: isTr ? 'Dönüştür' : 'Convert',
        onPressed: () {
          if (rootNavigator != null && rootNavigator.mounted) {
            GoldDiamondExchangeSheet.show(rootNavigator.context);
          }
        },
      ),
      duration: const Duration(seconds: 3),
    ),
  );
}

class IrfanQuizJokerCurrencySheet extends StatelessWidget {
  final String title;
  final int goldCost;
  final int diamondCost;
  final int currentGold;
  final int currentDiamonds;

  const IrfanQuizJokerCurrencySheet({
    super.key,
    required this.title,
    required this.goldCost,
    required this.diamondCost,
    required this.currentGold,
    required this.currentDiamonds,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final canPayGold = currentGold >= goldCost;
    final canPayDiamond = currentDiamonds >= diamondCost;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colors.secondaryTextAlt.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _CurrencyChoiceButton(
                    enabled: canPayGold,
                    label: isTr
                        ? '🪙 $goldCost Altın Kullan'
                        : '🪙 Spend $goldCost Gold',
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CurrencyChoiceButton(
                    enabled: canPayDiamond,
                    label: isTr
                        ? '💎 $diamondCost Elmas Kullan'
                        : '💎 Spend $diamondCost Diamond',
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyChoiceButton extends StatelessWidget {
  final bool enabled;
  final String label;
  final VoidCallback onTap;

  const _CurrencyChoiceButton({
    required this.enabled,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 13),
        side: BorderSide(color: enabled ? colors.accent : colors.borderStroke),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: enabled ? colors.primaryText : colors.secondaryTextAlt,
        ),
      ),
    );
  }
}

class IrfanQuizBottomAdvanceBar extends ConsumerWidget {
  const IrfanQuizBottomAdvanceBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAnswered = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.isAnswered),
    );
    if (!isAnswered) return const SizedBox.shrink();

    final currentIndex = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.currentIndex),
    );
    final total = ref.watch(
      irfanQuizNotifierProvider.select((s) => s.questions.length),
    );
    final isLast = currentIndex + 1 >= total;
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border(top: BorderSide(color: colors.borderStroke)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            HapticService.selectionClick();
            ref.read(irfanQuizNotifierProvider.notifier).nextQuestion();
          },
          icon: Icon(
            isLast ? Icons.emoji_events_rounded : Icons.arrow_forward_rounded,
            size: 19,
            color: Colors.white,
          ),
          label: Text(
            isLast
                ? (isTr ? 'Halkayı Tamamla' : 'Complete Session')
                : (isTr ? 'Sonraki Soru' : 'Next Question'),
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}
