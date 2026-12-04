import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../progress/state/progress_controller.dart';
import '../../services/rewarded_bonus_service.dart';
import '../../state/monetization_controller.dart';

/// Atölye içinde isteğe bağlı günlük +25 Akçe Kandil İkramı kartı.
class RewardedGiftCard extends ConsumerStatefulWidget {
  const RewardedGiftCard({super.key});

  @override
  ConsumerState<RewardedGiftCard> createState() => _RewardedGiftCardState();
}

class _RewardedGiftCardState extends ConsumerState<RewardedGiftCard> {
  bool _busy = false;

  Future<void> _claim() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final svc = ref.read(rewardedBonusServiceProvider);
      final isPlus =
          ref.read(monetizationControllerProvider).entitlement.isPlusActive;
      final todayKey = TurkishText.dateKey(DateTime.now());
      final ok = await svc.claimReward(
        placement: RewardedBonusPlacement.atelierCoinGift,
        dateKey: todayKey,
        isPlusActive: isPlus,
      );
      if (!ok || !mounted) return;
      final p = ref.read(progressControllerProvider).progress;
      await ref.read(progressControllerProvider.notifier).applyExternalProgress(
            p.copyWith(coins: p.coins + RewardedBonusService.coinGiftAmount),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '+${RewardedBonusService.coinGiftAmount} Akçe Kandil İkramı eklendi!',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final remaining =
        ref.watch(rewardedBonusServiceProvider).remainingClaimsToday(todayKey);
    final canClaim = remaining > 0 && !_busy;

    return GameTactileCard(
      padding: const EdgeInsets.all(14),
      borderColor: palette.inkOutline,
      borderRadius: 18,
      elevationDepth: 2.5,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.warmSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.volunteer_activism_rounded, color: palette.warm),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Günlük Kandil İkramı • +25 Akçe',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
                Text(
                  remaining > 0
                      ? 'Bugün kalan hak: $remaining / ${RewardedBonusService.maxDailyClaims}'
                      : 'Bugünkü tüm ikram hakları kullanıldı',
                  style: TextStyle(fontSize: 12, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TactileGameButton(
            compact: true,
            color: canClaim ? palette.warm : palette.inkMuted,
            label: _busy ? '...' : (remaining > 0 ? 'Al' : 'Doldu'),
            onPressed: canClaim ? _claim : null,
          ),
        ],
      ),
    );
  }
}
