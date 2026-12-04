import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../daily_quote/presentation/screens/daily_single_quote_screen.dart';
import '../../../dictionary/presentation/screens/dictionary_screen.dart';
import '../../../monetization/presentation/widgets/cuhela_plus_sheet.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../state/profile_achievements.dart';
import '../widgets/circular_badges_carousel.dart';
import '../widgets/divan_league_card.dart';
import '../widgets/evolving_companion_card.dart';
import '../widgets/player_avatar_widget.dart';
import '../widgets/profile_leaderboard_card.dart';
import '../widgets/profile_showcase_widgets.dart';
import '../widgets/solved_quotes_sheet.dart';
import '../widgets/stats_pack_section.dart';
import 'settings_screen.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bootstrapProvider);
    final nickname = ref.watch(playerNicknameProvider);
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final levelRepo = ref.watch(levelRepositoryProvider);
    final solvedLevels = levelRepo.levels
        .where((l) => progress.completedLevelIds.contains(l.id))
        .toList(growable: false);

    final rank = ProfileEvaluator.rankFor(progress);
    final badges = ProfileEvaluator.badgesFor(progress);

    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ProfileRankHeroCard(
            nickname: nickname,
            progress: progress,
            rank: rank,
            isPlusActive: isPlusActive,
            onAvatarTap: () => showAvatarPickerSheet(context, ref),
            onBack: Navigator.of(context).canPop()
                ? () => Navigator.of(context).pop()
                : null,
            onOpenSettings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            children: [
              CircularBadgesCarousel(badges: badges),
              const SizedBox(height: 18),
              EvolvingCompanionCard(
                progress: progress,
                onLightLantern: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DailySingleQuoteScreen(),
                  ),
                ),
                onOpenAccessories: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AtelierScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const ProfileLeaderboardCard(),
              const SizedBox(height: 14),
              DivanLeagueCard(progress: progress),
              const SizedBox(height: 18),
              ProfileCollectionRow(
                solvedCount: solvedLevels.length,
                discoveredWordsCount: progress.discoveredWords.length,
                isPlusActive: isPlusActive,
                onOpenQuotes: () => _openSolvedQuotes(context, solvedLevels),
                onOpenWordChest: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const DictionaryScreen()),
                ),
                onOpenAtelier: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
                ),
                onOpenPlus: () => showCuhelaPlusSheet(context),
              ),
              StatsPackSection(
                packs: levelRepo.packs,
                levelRepo: levelRepo,
                progress: progress,
                isPlusActive: isPlusActive,
                onLockedPackTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }

  void _openSolvedQuotes(
    BuildContext context,
    List<PuzzleLevel> solvedLevels,
  ) {
    showModernPopup<void>(
      context: context,
      builder: (_) => SolvedQuotesSheet(
        solvedLevels: solvedLevels,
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
