import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../data/models/player_progress.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../daily_quote/presentation/screens/daily_single_quote_screen.dart';
import '../../../navigation/app_shell.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../../puzzle/presentation/widgets/daily_quests_sheet.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../../stats/presentation/widgets/solved_quotes_sheet.dart';
import '../widgets/daily_rituals_strip.dart';
import '../widgets/isometric_home_hud.dart';
import '../widgets/isometric_journey_world.dart';
import '../widgets/medrese_callout_and_unlock.dart';
import 'medrese_sessions_screen.dart';

class HomeLobbyScreen extends ConsumerStatefulWidget {
  const HomeLobbyScreen({super.key});

  @override
  ConsumerState<HomeLobbyScreen> createState() => _HomeLobbyScreenState();
}

class _HomeLobbyScreenState extends ConsumerState<HomeLobbyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(progressControllerProvider);
      if (!state.isInitialized) {
        ref.read(progressControllerProvider.notifier).init();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(progressControllerProvider);
    if (state.isLoading && !state.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return _IsometricLobbyView(state: state);
  }
}

class _IsometricLobbyView extends ConsumerWidget {
  const _IsometricLobbyView({required this.state});

  final ProgressState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nickname = ref.watch(playerNicknameProvider);
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    final progress = state.progress;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final unlockedCount =
        packs.where((p) => progress.unlockedPackIds.contains(p.id)).length;

    return Stack(
      children: [
        Positioned.fill(
          child: packs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : IsometricJourneyWorld(
                  packs: packs,
                  progress: progress,
                  nickname: nickname,
                  onSelectPack: controller.selectPack,
                  onEnterMedrese: (pack) => _enterMedrese(context, pack.id),
                  onLockedMedreseTap: (pack, spec) => showLockedMedreseSheet(
                    context: context,
                    pack: pack,
                    spec: spec,
                    playerCoins: progress.coins,
                    quoteCount: levelRepo.levelsInPack(pack.id).length,
                    onPurchase: () => controller.purchasePack(pack.id),
                    onOpenAtelier: () => _openAtelier(context),
                  ),
                ),
        ),
        Positioned.fill(
          child: SafeArea(
            child: IsometricHomeHud(
              nickname: nickname,
              progress: progress,
              todayKey: todayKey,
              unlockedMedreseCount: unlockedCount,
              totalMedreseCount: packs.length,
              onAvatarTap: () =>
                  ref.read(navigationIndexProvider.notifier).state = 1,
              onOpenQuests: () => _openQuests(context, progress, todayKey),
              onOpenAtelier: () => _openAtelier(context),
              onOpenDaily27: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DailyChallengeScreen(),
                ),
              ),
              onOpenRituals: () =>
                  _openRitualsSheet(context, progress, controller, todayKey),
              onOpenSolvedQuotes: () =>
                  _openSolvedQuotes(context, ref, progress),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _enterMedrese(BuildContext context, String packId) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => MedreseSessionsScreen(packId: packId),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openAtelier(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
    );
  }

  void _openQuests(
    BuildContext context,
    PlayerProgress progress,
    String todayKey,
  ) {
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DailyQuestsSheet(quests: quests),
    );
  }

  void _openSolvedQuotes(
    BuildContext context,
    WidgetRef ref,
    PlayerProgress progress,
  ) {
    final solved = ref
        .read(levelRepositoryProvider)
        .levels
        .where((l) => progress.completedLevelIds.contains(l.id))
        .toList(growable: false);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SolvedQuotesSheet(
        solvedLevels: solved,
        onOpenShareStudio: (lvl) {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => QuoteShareStudioScreen(level: lvl),
            ),
          );
        },
      ),
    );
  }

  void _openRitualsSheet(
    BuildContext context,
    PlayerProgress progress,
    ProgressController controller,
    String todayKey,
  ) {
    final palette = context.palette;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          18 + MediaQuery.paddingOf(ctx).bottom,
        ),
        decoration: BoxDecoration(
          color: palette.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: palette.border, width: 1.5)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: palette.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            DailyRitualsStrip(
              progress: progress,
              todayKey: todayKey,
              onPlayDailyQuote: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DailySingleQuoteScreen(),
                  ),
                );
              },
              onClaimChest: () async {
                final reward = await controller.claimDailyChest();
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (reward == null || !context.mounted) return;
                final extra =
                    reward.grantsFreeze ? ' + 1 Seri Koruma Mührü!' : '';
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Gün ${reward.dayNumber} Sandığı: +${reward.coins} Akçe$extra',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
