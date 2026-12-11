import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../daily_quote/presentation/screens/daily_single_quote_screen.dart';
import '../../../dictionary/presentation/screens/dictionary_screen.dart';
import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../../monetization/presentation/widgets/cuhela_plus_sheet.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../state/profile_achievements.dart';
import '../widgets/circular_badges_carousel.dart';
import '../widgets/divan_league_card.dart';
import '../widgets/evolving_companion_card.dart';
import '../widgets/player_avatar_widget.dart';
import '../widgets/profile_collection_section.dart';
import '../widgets/profile_identity_header.dart';
import '../widgets/profile_leaderboard_card.dart';
import '../widgets/profile_runner_career_card.dart';
import '../widgets/solved_quotes_sheet.dart';
import '../widgets/stats_pack_section.dart';
import 'settings_screen.dart';

/// 3-tab Twilight Petroleum-Glass & Gold Profile harmonizing runner career,
/// scholar rank, badges, and all 23 historical Medrese works.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    ref.watch(bootstrapProvider);
    final nickname = ref.watch(playerNicknameProvider);
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final economy = ref.watch(runnerEconomyControllerProvider);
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
      backgroundColor: TownTwilightPalette.courtyardTop,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TownTwilightPalette.courtyardTop,
              TownTwilightPalette.courtyardMid,
              TownTwilightPalette.courtyardBottom,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              ProfileTwilightTopBar(
                onBack: Navigator.of(context).canPop()
                    ? () => Navigator.of(context).pop()
                    : null,
                onOpenSettings: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    ProfileIdentityCard(
                      nickname: nickname,
                      progress: progress,
                      rank: rank,
                      economy: economy,
                      isPlusActive: isPlusActive,
                      onAvatarTap: () => showAvatarPickerSheet(context, ref),
                    ),
                    const SizedBox(height: 14),
                    _ProfileSegmentBar(
                      selectedTab: _selectedTab,
                      onChanged: (idx) => setState(() => _selectedTab = idx),
                    ),
                    const SizedBox(height: 16),
                    if (_selectedTab == 0) ...[
                      ProfileRunnerCareerCard(economy: economy),
                      const SizedBox(height: 14),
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
                      const SizedBox(height: 14),
                      ProfileCollectionSection(
                        progress: progress,
                        solvedCount: solvedLevels.length,
                        discoveredWordsCount: progress.discoveredWords.length,
                        isPlusActive: isPlusActive,
                        onOpenQuotes: () => _openSolvedQuotes(context, solvedLevels),
                        onOpenWordChest: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const DictionaryScreen(),
                          ),
                        ),
                        onOpenAtelier: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AtelierScreen(),
                          ),
                        ),
                        onOpenPlus: () => showCuhelaPlusSheet(context),
                        onOpenLeaderboard: () => _openLeaderboardPopup(context, progress),
                      ),
                    ] else if (_selectedTab == 1)
                      CircularBadgesCarousel(badges: badges, twilightGrid: true)
                    else
                      StatsPackSection(
                        packs: levelRepo.packs,
                        levelRepo: levelRepo,
                        progress: progress,
                        isPlusActive: isPlusActive,
                        twilightStyle: true,
                        onLockedPackTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AtelierScreen(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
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

  void _openLeaderboardPopup(BuildContext context, PlayerProgress progress) {
    final palette = context.palette;
    showModernPopup<void>(
      context: context,
      maxWidth: 420,
      builder: (ctx) => Container(
        color: palette.canvas,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sıralama & Haftalık Lig',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const ProfileLeaderboardCard(),
              const SizedBox(height: 12),
              LiveDivanLeagueCard(progress: progress),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSegmentBar extends StatelessWidget {
  const _ProfileSegmentBar({
    required this.selectedTab,
    required this.onChanged,
  });

  final int selectedTab;
  final ValueChanged<int> onChanged;

  static const _tabs = [
    (key: Key('profile_tab_general'), label: 'Genel'),
    (key: Key('profile_tab_badges'), label: 'Başarımlar'),
    (key: Key('profile_tab_corpus'), label: 'Külliyat'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TownTwilightPalette.hudBorder, width: 1.2),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: GestureDetector(
                key: _tabs[i].key,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selectedTab == i
                        ? TownTwilightPalette.emerald
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: selectedTab == i
                        ? Border.all(color: TownTwilightPalette.goldSoft, width: 1)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      _tabs[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: selectedTab == i
                            ? Colors.white
                            : TownTwilightPalette.hudTextMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
