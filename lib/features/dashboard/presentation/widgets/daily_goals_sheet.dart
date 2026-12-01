import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/golden_day_service.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import 'daily_goals_reward_banner.dart';
import 'daily_goals_row_card.dart';
import 'surprise_chest_dialog.dart';

class DailyGoalsSheet extends ConsumerWidget {
  const DailyGoalsSheet({super.key});

  static void invalidateChestProviders(ProviderContainer container) {
    container.invalidate(dailyGoalsStatusProvider);
    container.invalidate(userProfileStreamProvider);
    container.invalidate(diamondCountProvider);
    container.invalidate(goldCountProvider);
    container.invalidate(userStreakStreamProvider);
  }

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const DailyGoalsSheet(),
    );
  }

  void _openGoalShareCard({
    required BuildContext context,
    required String goalTitle,
    required String category,
    required int currentCount,
    required int targetCount,
    required ZikirShareCardTheme theme,
  }) {
    HapticService.selectionClick();
    ZikirSharePreviewModal.show(
      context: context,
      zikirName: goalTitle,
      category: category,
      currentCount: currentCount,
      targetCount: targetCount,
      totalCount: currentCount,
      initialTheme: theme,
      initialShowCounterStats: false,
    );
  }

  Future<void> _handleOpenChest(BuildContext context, WidgetRef ref) async {
    HapticService.selectionClick();
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final container = ProviderScope.containerOf(context, listen: false);
    final gamification = ref.read(gamificationNotifierProvider);
    final isTurkish = context.l10n.isTurkish;
    Navigator.of(context).pop();
    try {
      final reward = await gamification.openSurpriseChest(isTurkish: isTurkish);
      if (!rootNavigator.mounted) return;
      invalidateChestProviders(container);
      if (reward != null && rootNavigator.mounted) {
        await SurpriseChestDialog.show(rootNavigator.context, reward: reward);
        if (!rootNavigator.mounted) return;
        invalidateChestProviders(container);
      }
    } catch (e, st) {
      debugPrint('[DailyGoalsSheet] openSurpriseChest error: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final statusAsync = ref.watch(dailyGoalsStatusProvider);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: statusAsync.when(
          data: (status) => _DailyGoalsContentBody(
            status: status,
            onShareCard: _openGoalShareCard,
            onOpenChest: () => _handleOpenChest(context, ref),
          ),
          loading: () => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

typedef _OpenGoalShareFn = void Function({
  required BuildContext context,
  required String goalTitle,
  required String category,
  required int currentCount,
  required int targetCount,
  required ZikirShareCardTheme theme,
});

class _DailyGoalsContentBody extends StatelessWidget {
  final DailyGoalsStatus status;
  final _OpenGoalShareFn onShareCard;
  final VoidCallback onOpenChest;

  const _DailyGoalsContentBody({
    required this.status,
    required this.onShareCard,
    required this.onOpenChest,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isGold = status.isGoldCompleted;
    final prayerSubtitle = status.isExcusedMode
        ? (l10n.isTurkish
            ? 'Zaruri hal nedeniyle muaf tutuldu'
            : 'Excused due to special day')
        : (status.isPrayersMet && status.completedPrayersCount < 5
            ? (l10n.isTurkish
                ? 'Vakti gelen namazlar kılındı (${status.completedPrayersCount} / 5)'
                : 'Due prayers completed (${status.completedPrayersCount} / 5)')
            : '${status.completedPrayersCount} / 5 vakit kılındı');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DailyGoalsSheetHeader(
          completedCount: status.completedGoalsCount,
          totalCount: status.totalActiveGoals,
          isGold: isGold,
        ),
        const SizedBox(height: 16),
        DailyGoalRowCard(
          icon: '🕌',
          title: l10n.isTurkish ? '5 Vakit Farz Namaz' : '5 Daily Prayers',
          subtitle: prayerSubtitle,
          isDone: status.isExcusedMode || status.isPrayersMet,
          isMandatory: true,
          isExcused: status.isExcusedMode,
          onShareTap: () => onShareCard(
            context: context,
            goalTitle: l10n.isTurkish
                ? '5 Vakit Namaz & Secde Huzuru'
                : '5 Daily Prayers & Prostration',
            category: 'Namaz',
            currentCount: status.completedPrayersCount,
            targetCount: 5,
            theme: ZikirShareCardTheme.turquoiseDome,
          ),
        ),
        if (status.isZikirGoalEnabled)
          DailyGoalRowCard(
            icon: '📿',
            title: l10n.isTurkish ? 'Günlük Zikir Hedefi' : 'Daily Dhikr Goal',
            subtitle: '${status.todayZikirCount} / ${status.zikirGoal} zikir',
            isDone: status.isZikirMet,
            onShareTap: () => onShareCard(
              context: context,
              goalTitle: l10n.isTurkish
                  ? 'Günlük Zikir & Kalbin Huzuru'
                  : 'Daily Dhikr & Peace of Heart',
              category: 'Zikir',
              currentCount: status.todayZikirCount,
              targetCount: status.zikirGoal,
              theme: ZikirShareCardTheme.emeraldSufi,
            ),
          ),
        if (status.isKuranGoalEnabled)
          DailyGoalRowCard(
            icon: '📖',
            title: l10n.isTurkish ? 'Kur\'an-ı Kerim' : 'Holy Quran',
            subtitle: status.isExcusedMode
                ? (l10n.isTurkish
                    ? 'Zaruri hal nedeniyle muaf tutuldu'
                    : 'Excused due to special day')
                : '${status.todayKuranPages} / ${status.kuranGoal} sayfa',
            isDone: status.isExcusedMode || status.isKuranMet,
            isExcused: status.isExcusedMode,
            onShareTap: () => onShareCard(
              context: context,
              goalTitle: l10n.isTurkish
                  ? 'Kur’an-ı Kerim Tilaveti'
                  : 'Holy Quran Recitation',
              category: 'Kur’an',
              currentCount: status.todayKuranPages,
              targetCount: status.kuranGoal,
              theme: ZikirShareCardTheme.fajrDawn,
            ),
          ),
        if (status.isEzberGoalEnabled)
          DailyGoalRowCard(
            icon: '🧠',
            title: l10n.isTurkish ? 'Ezber / Hafızlık' : 'Memorization',
            subtitle: '${status.todayEzberCount} / ${status.ezberGoal} tekrar',
            isDone: status.isEzberMet,
            onShareTap: () => onShareCard(
              context: context,
              goalTitle: l10n.isTurkish
                  ? 'Ezber & Hafızlık Gayreti'
                  : 'Quran Memorization & Hifz',
              category: 'Ezber',
              currentCount: status.todayEzberCount,
              targetCount: status.ezberGoal,
              theme: ZikirShareCardTheme.royalAmethyst,
            ),
          ),
        if (status.isKazaGoalEnabled)
          DailyGoalRowCard(
            icon: '⚖️',
            title: l10n.isTurkish
                ? 'Kaza Namazı Telafisi'
                : 'Missed Prayer Make-up',
            subtitle: '${status.todayKazaCount} / ${status.kazaGoal} kaza',
            isDone: status.isKazaMet,
            onShareTap: () => onShareCard(
              context: context,
              goalTitle: l10n.isTurkish
                  ? 'Kaza Telafisi & İstiğfar'
                  : 'Missed Prayer Make-up & Repentance',
              category: 'Kaza & Tövbe',
              currentCount: status.todayKazaCount,
              targetCount: status.kazaGoal,
              theme: ZikirShareCardTheme.roseAmber,
            ),
          ),
        const SizedBox(height: 16),
        if (isGold)
          DailyGoalsChestBanner(
            isDark: isDark,
            isClaimed: status.isChestClaimed,
            onOpenChest: onOpenChest,
            onShareGoldenDay: () => onShareCard(
              context: context,
              goalTitle: l10n.isTurkish
                  ? 'Altın Gün & İbadette İstikamet'
                  : 'Golden Day & Steadfastness',
              category: 'Altın Gün',
              currentCount: status.completedGoalsCount,
              targetCount: status.totalActiveGoals,
              theme: ZikirShareCardTheme.midnightGold,
            ),
          )
        else
          const DailyGoalsHintBanner(),
      ],
    );
  }
}
