import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../../session/presentation/screens/session_screen.dart';
import '../../../stats/presentation/widgets/solved_quotes_sheet.dart';
import '../widgets/lobby_header_bar.dart';
import '../widgets/lobby_risale_cards.dart';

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
    return _LobbyBody(
      state: state,
      onOpenAtelier: () => _openAtelier(context),
      onOpenSolvedQuotes: () => _openSolvedQuotes(context, state.progress),
    );
  }

  void _openAtelier(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
    );
  }

  void _openSolvedQuotes(BuildContext context, PlayerProgress progress) {
    final allLevels = ref.read(levelRepositoryProvider).levels;
    final solved = allLevels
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
}

class _LobbyBody extends ConsumerWidget {
  const _LobbyBody({
    required this.state,
    required this.onOpenAtelier,
    required this.onOpenSolvedQuotes,
  });

  final ProgressState state;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenSolvedQuotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nickname = ref.watch(playerNicknameProvider);
    final progress = state.progress;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final todayDone = progress.completedDailyDates.contains(todayKey);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        CurvedArenaHeader(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            children: [
              LobbyTopBar(
                progress: progress,
                todayKey: todayKey,
                onOpenAtelier: onOpenAtelier,
              ),
              const SizedBox(height: 10),
              LobbyPlayerGreetingRow(
                nickname: nickname,
                progress: progress,
                seal: ShopCatalog.sealBadgeById(progress.selectedSealId),
              ),
              const SizedBox(height: 12),
              DailyChallengeHeroCard(
                todayDone: todayDone,
                todayScore: progress.dailyChallengeScores[todayKey],
                streakDays: progress.streakDays,
                onStart: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DailyChallengeScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        _LobbyLowerContent(
          state: state,
          onOpenAtelier: onOpenAtelier,
          onOpenSolvedQuotes: onOpenSolvedQuotes,
        ),
      ],
    );
  }
}

class _LobbyLowerContent extends ConsumerWidget {
  const _LobbyLowerContent({
    required this.state,
    required this.onOpenAtelier,
    required this.onOpenSolvedQuotes,
  });

  final ProgressState state;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenSolvedQuotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final palette = context.palette;
    final theme = Theme.of(context);
    final progress = state.progress;
    final packs = levelRepo.packs;
    final selectedPack = levelRepo.packById(progress.selectedPackId) ??
        (packs.isNotEmpty ? packs.first : null);
    final selectedLevels = selectedPack == null
        ? const <PuzzleLevel>[]
        : levelRepo.levelsInPack(selectedPack.id);
    final selectedDone = selectedLevels
        .where((l) => progress.completedLevelIds.contains(l.id))
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      child: Column(
        children: [
          if (selectedPack != null) ...[
            ActiveBookSessionCard(
              pack: selectedPack,
              doneCount: selectedDone,
              totalCount: selectedLevels.length,
              quoteCount: progress.selectedSessionQuoteCount,
              onQuoteCountChanged: controller.setSessionQuoteCount,
              onStartSession: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SessionScreen(
                    packId: selectedPack.id,
                    quoteCount: progress.selectedSessionQuoteCount,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (packs.isNotEmpty) ...[
            KulliyatBooksShelf(
              packs: packs,
              progress: progress,
              levelRepo: levelRepo,
              onSelectPack: controller.selectPack,
              onOpenAtelier: onOpenAtelier,
            ),
            const SizedBox(height: 18),
          ],
          Row(
            children: [
              Expanded(
                child: LobbyQuickShortcutTile(
                  icon: Icons.format_quote_rounded,
                  title: 'Koleksiyon',
                  subtitle: '${progress.completedLevelIds.length} açılan söz',
                  onTap: onOpenSolvedQuotes,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LobbyQuickShortcutTile(
                  icon: Icons.storefront_outlined,
                  title: 'Atölye & Mağaza',
                  subtitle: 'Eserler & temalar',
                  onTap: onOpenAtelier,
                ),
              ),
            ],
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              state.errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(color: palette.danger),
            ),
          ],
        ],
      ),
    );
  }
}
