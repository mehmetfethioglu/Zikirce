import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/gamification_providers.dart';
import '../../services/daily_streak_service.dart';
import 'gold_diamond_exchange_controls.dart';
import 'gold_diamond_exchange_tabs.dart';
import 'streak_recovery_dialog.dart';

class GoldDiamondExchangeSheet extends ConsumerStatefulWidget {
  const GoldDiamondExchangeSheet({super.key});

  static Future<void> show(BuildContext context) {
    if (!context.mounted) return Future<void>.value();
    final rootNavigator = Navigator.maybeOf(context, rootNavigator: true);
    if (rootNavigator == null || !rootNavigator.mounted) {
      return Future<void>.value();
    }
    return showModalBottomSheet<void>(
      context: rootNavigator.context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const GoldDiamondExchangeSheet(),
    );
  }

  @override
  ConsumerState<GoldDiamondExchangeSheet> createState() =>
      _GoldDiamondExchangeSheetState();
}

class _GoldDiamondExchangeSheetState
    extends ConsumerState<GoldDiamondExchangeSheet> {
  int _selectedTab = 0;
  int _diamondsToBuy = 1;
  int _shieldsToBuy = 1;
  bool _isProcessing = false;

  void _selectDiamondPack(int diamonds, int maxPossible) {
    HapticFeedback.selectionClick();
    setState(() {
      _diamondsToBuy = diamonds.clamp(1, maxPossible > 0 ? maxPossible : 1);
    });
  }

  void _selectShieldPack(int shields, int maxPossible) {
    HapticFeedback.selectionClick();
    setState(() {
      _shieldsToBuy = shields.clamp(1, maxPossible > 0 ? maxPossible : 1);
    });
  }

  void _showSuccessSnack(String emoji, String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: bgColor,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _performGoldExchange(int goldCount) async {
    final goldCost = _diamondsToBuy * 5;
    if (goldCount < goldCost || _isProcessing) return;
    setState(() => _isProcessing = true);
    final success = await ref
        .read(gamificationNotifierProvider)
        .convertGoldToDiamonds(goldCost);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    final l10n = context.l10n;
    if (success) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      _showSuccessSnack(
        '💎',
        l10n.isTurkish
            ? '$_diamondsToBuy Elmas hesabınıza eklendi!'
            : '$_diamondsToBuy Diamonds added to your account!',
        const Color(0xFF0D9488),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.translate('Exchange_InsufficientGold')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _performShieldExchange(int diamondsCount) async {
    final diamondCost = _shieldsToBuy * 5;
    if (diamondsCount < diamondCost || _isProcessing) return;
    setState(() => _isProcessing = true);
    final success = await ref
        .read(gamificationNotifierProvider)
        .buyShieldWithDiamonds(_shieldsToBuy);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    final l10n = context.l10n;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.isTurkish ? 'Yetersiz Elmas!' : 'Insufficient Diamonds!',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    final db = ref.read(databaseProvider);
    final hasRepairable =
        await DailyStreakService.hasRepairableHistoricalStreak(db);
    if (hasRepairable && mounted) {
      final streak =
          (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
      final unrepaired = await DailyStreakService.getUnrepairedGapDays(db);
      if (streak != null && mounted) {
        await StreakRecoveryDialog.show(
          context,
          bestStreak: streak.bestStreak,
          currentStreak: streak.currentStreak,
          availableShields: streak.freezeCount,
          remainingGaps: unrepaired.isEmpty ? 1 : unrepaired.length,
          onBuyShieldTap: GoldDiamondExchangeSheet.show,
        );
        return;
      }
    }
    if (mounted) {
      _showSuccessSnack(
        '🛡️',
        l10n.isTurkish
            ? '$_shieldsToBuy Seri Koruma Kalkanı envanterinize eklendi!'
            : '$_shieldsToBuy Streak Shield(s) added to inventory!',
        const Color(0xFF059669),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final goldCount = ref.watch(goldCountProvider).valueOrNull ?? 0;
    final diamondsCount = ref.watch(diamondCountProvider).valueOrNull ?? 0;
    final shieldCount =
        ref.watch(userStreakStreamProvider).valueOrNull?.freezeCount ?? 3;
    final maxDiamonds = goldCount ~/ 5;
    final maxShields = diamondsCount ~/ 5;

    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        14,
        22,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExchangeSheetHeader(
              selectedTab: _selectedTab,
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 16),
            ExchangeTabSwitcher(
              selectedTab: _selectedTab,
              onSelectTab: (tab) => setState(() => _selectedTab = tab),
            ),
            const SizedBox(height: 14),
            ExchangeBalancesBar(
              goldCount: goldCount,
              diamondsCount: diamondsCount,
              shieldCount: shieldCount,
            ),
            const SizedBox(height: 12),
            ExchangeRateBanner(selectedTab: _selectedTab),
            const SizedBox(height: 14),
            if (_selectedTab == 0)
              GoldToDiamondExchangeTab(
                goldCount: goldCount,
                diamondsToBuy: _diamondsToBuy,
                maxPossibleDiamonds: maxDiamonds,
                isProcessing: _isProcessing,
                onSelectPack: (d) => _selectDiamondPack(d, maxDiamonds),
                onDecrement: () => setState(() => _diamondsToBuy--),
                onIncrement: () => setState(() => _diamondsToBuy++),
                onConfirm: () => _performGoldExchange(goldCount),
              )
            else
              DiamondToShieldExchangeTab(
                diamondsCount: diamondsCount,
                shieldsToBuy: _shieldsToBuy,
                maxPossibleShields: maxShields,
                isProcessing: _isProcessing,
                onSelectPack: (s) => _selectShieldPack(s, maxShields),
                onDecrement: () => setState(() => _shieldsToBuy--),
                onIncrement: () => setState(() => _shieldsToBuy++),
                onConfirm: () => _performShieldExchange(diamondsCount),
              ),
          ],
        ),
      ),
    );
  }
}
