import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../monetization/services/rewarded_bonus_service.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../state/session_controller.dart';
import '../../state/session_state.dart';

class TimeoutChoiceView extends ConsumerWidget {
  const TimeoutChoiceView({
    super.key,
    required this.state,
    required this.controller,
  });

  final MultiQuoteSessionState state;
  final SessionController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final coins =
        ref.watch(progressControllerProvider.select((s) => s.progress.coins));
    final found = state.foundWords.length;
    final total = state.session.targetWordCount;
    final remaining = (total - found).clamp(0, total);
    final cost = state.nextExtensionCost;
    final grantsUnlimited = state.nextExtensionGrantsUnlimited;
    final canAfford = coins >= cost;
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final todayKey = TurkishText.dateKey(DateTime.now());
    final remainingClaims =
        ref.watch(rewardedBonusServiceProvider).remainingClaimsToday(todayKey);

    return ColoredBox(
      color: palette.canvas,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
          children: [
            const Spacer(),
            _TimeoutEmblem(dangerColor: palette.danger),
            const SizedBox(height: 18),
            Text(
              'Süre Doldu!',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              grantsUnlimited
                  ? '$total kelimeden $found tanesini yakaladın.\n2. ek süreyle tüm kelimeleri bulana kadar süre sınırı kalkar.'
                  : '$total kelimeden $found tanesini yakaladın.\nTahtada hâlâ $remaining kelime bekliyor!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.45, color: palette.inkMuted),
            ),
            const SizedBox(height: 18),
            _CoinBalanceChip(coins: coins, palette: palette),
            const Spacer(),
            TactileGameButton(
              expanded: true,
              color: canAfford ? palette.warm : palette.inkMuted,
              icon: grantsUnlimited
                  ? Icons.all_inclusive_rounded
                  : Icons.more_time_rounded,
              label: grantsUnlimited
                  ? 'Süresiz Devam Et ($cost Akçe)'
                  : '+${SessionController.extensionSeconds} sn Süre Al ($cost Akçe)',
              onPressed: () => _onExtendPressed(context, cost),
            ),
            const SizedBox(height: 12),
            if (remainingClaims > 0) ...[
              TactileGameButton(
                expanded: true,
                color: palette.accent,
                icon: Icons.bolt_rounded,
                label: isPlusActive
                    ? '+${RewardedBonusService.timeoutBonusSeconds} sn Ek Süre (Plus Anında)'
                    : '+${RewardedBonusService.timeoutBonusSeconds} sn Ücretsiz Ek Süre (Kandil İkramı • $remainingClaims/3)',
                onPressed: () =>
                    _onRewardedPressed(context, ref, todayKey, isPlusActive),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: controller.enterQuoteGuessPhase,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('Bulunanlarla Vecize Tahminine Geç →'),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Future<void> _onRewardedPressed(
    BuildContext context,
    WidgetRef ref,
    String todayKey,
    bool isPlusActive,
  ) async {
    final granted = await ref.read(rewardedBonusServiceProvider).claimReward(
          placement: RewardedBonusPlacement.timeoutExtraTime,
          dateKey: todayKey,
          isPlusActive: isPlusActive,
        );
    if (granted) {
      controller.grantRewardedTimeExtension(
        seconds: RewardedBonusService.timeoutBonusSeconds,
      );
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Günlük ücretsiz ek süre hakkı doldu.')),
      );
    }
  }

  Future<void> _onExtendPressed(BuildContext context, int cost) async {
    final ok = await controller.buyTimeExtension();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Süre uzatmak için $cost Akçe gerekli.')),
      );
    }
  }
}

class _TimeoutEmblem extends StatelessWidget {
  const _TimeoutEmblem({required this.dangerColor});

  final Color dangerColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dangerColor.withValues(alpha: 0.14),
        border: Border.all(
          color: dangerColor.withValues(alpha: 0.45),
          width: 2.5,
        ),
      ),
      child: Icon(Icons.hourglass_bottom_rounded, size: 42, color: dangerColor),
    );
  }
}

class _CoinBalanceChip extends StatelessWidget {
  const _CoinBalanceChip({required this.coins, required this.palette});

  final int coins;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: palette.warmSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.warm.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.toll_rounded, size: 17, color: palette.warm),
          const SizedBox(width: 6),
          Text(
            'Mevcut Bakiyen: $coins Akçe',
            style: TextStyle(fontWeight: FontWeight.w800, color: palette.warm),
          ),
        ],
      ),
    );
  }
}
