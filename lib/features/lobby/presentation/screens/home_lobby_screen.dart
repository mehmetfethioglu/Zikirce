import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/player_progress.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../daily_challenge/presentation/widgets/challenge_share_sheet.dart';
import '../../../daily_quote/presentation/screens/daily_single_quote_screen.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../../puzzle/presentation/widgets/daily_quests_sheet.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../../release_notes/domain/release_notes_catalog.dart';
import '../../../release_notes/presentation/widgets/release_notes_sheet.dart';
import '../../../stats/presentation/screens/stats_screen.dart';
import '../../../stats/presentation/widgets/solved_quotes_sheet.dart';
import '../../world_25d/lobby_island_state.dart';
import '../../world_25d/town_loot_controller.dart';
import '../../world_25d/town_loot_models.dart';
import '../../world_25d/town_map_data.dart';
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

class _IsometricLobbyView extends ConsumerStatefulWidget {
  const _IsometricLobbyView({required this.state});

  final ProgressState state;

  @override
  ConsumerState<_IsometricLobbyView> createState() => _IsometricLobbyViewState();
}

class _IsometricLobbyViewState extends ConsumerState<_IsometricLobbyView> {
  late final TownWorldController _worldController;
  LobbyIslandState _islandState = const LobbyIslandState.stats();
  Timer? _noticeTimer;
  bool _checkedReleaseNotes = false;
  int _sessionHarvestCoins = 0;
  int _sessionHarvestIrfan = 0;

  @override
  void initState() {
    super.initState();
    _worldController = TownWorldController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nick = ref.read(playerNicknameProvider);
      _showNotice(
        'Hoş geldin, $nick!',
        subtitle: 'Halil seni karşılıyor • Bir kubbeye dokun',
      );
      ref.read(telemetryServiceProvider).track('app_open');
      _maybeShowReleaseNotes();
    });
  }

  @override
  void didUpdateWidget(covariant _IsometricLobbyView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_checkedReleaseNotes && widget.state.isInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeShowReleaseNotes();
      });
    }
  }

  void _maybeShowReleaseNotes() {
    if (_checkedReleaseNotes || !widget.state.isInitialized) return;
    _checkedReleaseNotes = true;
    final p = widget.state.progress;
    if (p.hasSeenOnboarding && p.lastSeenReleaseVersion != kCurrentAppVersion) {
      unawaited(
        ref
            .read(progressControllerProvider.notifier)
            .markReleaseNotesSeen(kCurrentAppVersion),
      );
      unawaited(showReleaseNotesSheet(context));
    }
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _worldController.dispose();
    super.dispose();
  }

  void _dismissIsland() {
    _noticeTimer?.cancel();
    if (_islandState.mode != LobbyIslandMode.stats) {
      setState(() => _islandState = const LobbyIslandState.stats());
    }
  }

  void _showNotice(String title, {String subtitle = ''}) {
    _noticeTimer?.cancel();
    setState(() {
      _islandState = LobbyIslandState.notice(title: title, subtitle: subtitle);
    });
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      if (_islandState.mode == LobbyIslandMode.notice) {
        setState(() => _islandState = const LobbyIslandState.stats());
      }
    });
  }

  void _onLandmarkTap(TownLandmarkTap tap, PlayerProgress progress, String todayKey) {
    _noticeTimer?.cancel();
    final levelRepo = ref.read(levelRepositoryProvider);
    setState(() {
      _islandState = buildLandmarkIslandState(
        tap: tap,
        progress: progress,
        todayKey: todayKey,
        levelsForPack: levelRepo.levelsInPack,
      );
    });
  }

  void _onIslandAction(PlayerProgress progress) {
    if (_islandState.mode != LobbyIslandMode.landmark) return;
    final anchorId = _islandState.anchorId;
    if (anchorId == null) return;

    if (_islandState.isLocked && _islandState.pack != null && _islandState.spec != null) {
      final pack = _islandState.pack!;
      final spec = _islandState.spec!;
      final controller = ref.read(progressControllerProvider.notifier);
      final levelRepo = ref.read(levelRepositoryProvider);
      showLockedMedreseSheet(
        context: context,
        pack: pack,
        spec: spec,
        playerCoins: progress.coins,
        quoteCount: levelRepo.levelsInPack(pack.id).length,
        onPurchase: () async {
          final ok = await controller.purchasePack(pack.id);
          if (ok && mounted) _dismissIsland();
          return ok;
        },
        onOpenAtelier: () => _openAtelier(context),
      );
      return;
    }

    _worldController.walkToAnchor(anchorId);
  }

  Future<TownLootCollectionResult> _handleHarvestCheck(Offset halilNorm) async {
    final res = await ref
        .read(townLootControllerProvider.notifier)
        .collectNearby(halilNorm: halilNorm);
    if (!mounted || res.isEmpty) return res;
    _sessionHarvestCoins += res.totalCoins;
    _sessionHarvestIrfan += res.totalIrfan;
    final remaining = ref.read(townLootControllerProvider).drops;
    if (remaining.isEmpty) {
      final coins = _sessionHarvestCoins;
      final irfan = _sessionHarvestIrfan;
      _sessionHarvestCoins = 0;
      _sessionHarvestIrfan = 0;
      final parts = <String>[
        if (coins > 0) '+$coins Akçe',
        if (irfan > 0) '+$irfan İrfan',
      ];
      if (parts.isNotEmpty) {
        _showNotice('Bereket Hasadı Toplandı!', subtitle: parts.join(' • '));
      }
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    final nickname = ref.watch(playerNicknameProvider);
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    final progress = widget.state.progress;
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final todayKey = TurkishText.dateKey(DateTime.now());
    final daily27Done = progress.completedDailyDates.contains(todayKey);
    final lootDrops = ref.watch(townLootControllerProvider.select((s) => s.drops));
    final anchorProg = computeMedreseAnchorProgress(
      mapData: TownMapData.fallback,
      packs: packs,
      progress: progress,
      levelsForPack: levelRepo.levelsInPack,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: packs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : IsometricJourneyWorld(
                  packs: packs,
                  progress: progress,
                  nickname: nickname,
                  worldController: _worldController,
                  selectedAnchorId: _islandState.anchorId,
                  daily27Completed: daily27Done,
                  isPlusActive: isPlusActive,
                  progressedAnchorIds: anchorProg.progressedIds,
                  completedAnchorIds: anchorProg.completedIds,
                  activePackAnchorId: anchorProg.activePackAnchorId,
                  lootDrops: lootDrops,
                  onCheckHarvestAt: _handleHarvestCheck,
                  onSelectPack: (packId) =>
                      controller.selectPack(packId, bypassLock: isPlusActive),
                  onEnterMedrese: (pack) => _enterMedrese(context, pack.id),
                  onEnterDaily27: () => _enterDaily27(context),
                  onLandmarkTap: (tap) => _onLandmarkTap(tap, progress, todayKey),
                  onWalkStarted: (title) {
                    _noticeTimer?.cancel();
                    setState(() {
                      _islandState = LobbyIslandState.walking(
                        anchorId: _islandState.anchorId ?? '',
                        kind: _islandState.kind ?? TownLandmarkKind.medrese,
                        title: title,
                      );
                    });
                  },
                  onWalkEnded: ({arrivalNotice}) {
                    if (arrivalNotice != null) {
                      _showNotice(arrivalNotice);
                    } else {
                      _dismissIsland();
                    }
                  },
                  onClearSelection: _dismissIsland,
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
              islandState: _islandState,
              onAvatarTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              ),
              onOpenQuests: () => _openQuests(context, progress, todayKey),
              onOpenAtelier: () => _openAtelier(context),
              onOpenRituals: () => _openRitualsSheet(context, progress, controller, todayKey),
              onOpenSolvedQuotes: () => _openSolvedQuotes(context, ref, progress),
              onOpenChallenge: () => showChallengeShareSheet(context),
              onIslandAction: () => _onIslandAction(progress),
              onIslandDismiss: _dismissIsland,
              pendingLootCount: lootDrops.length,
              onSweepHarvest: lootDrops.isEmpty
                  ? null
                  : () => _worldController.walkToPoint(lootDrops.first.offset),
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
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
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

  Future<void> _enterDaily27(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DailyChallengeScreen()),
    );
  }

  void _openAtelier(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
    );
  }

  void _openQuests(BuildContext context, PlayerProgress progress, String todayKey) {
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    showModernPopup<void>(
      context: context,
      builder: (_) => DailyQuestsSheet(quests: quests),
    );
  }

  void _openSolvedQuotes(BuildContext context, WidgetRef ref, PlayerProgress progress) {
    final solved = ref
        .read(levelRepositoryProvider)
        .levels
        .where((l) => progress.completedLevelIds.contains(l.id))
        .toList(growable: false);
    showModernPopup<void>(
      context: context,
      builder: (_) => SolvedQuotesSheet(
        solvedLevels: solved,
        onOpenShareStudio: (lvl) {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => QuoteShareStudioScreen(level: lvl)),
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
    showModernPopup<void>(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        decoration: BoxDecoration(
          color: palette.canvas,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.border, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Günlük Sandık & Vecize',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.ink),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            DailyRitualsStrip(
              progress: progress,
              todayKey: todayKey,
              onPlayDailyQuote: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const DailySingleQuoteScreen()),
                );
              },
              onClaimChest: () async {
                final reward = await controller.claimDailyChest();
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (reward == null || !mounted) return;
                final extra = reward.grantsFreeze ? ' + 1 Seri Koruma Mührü!' : '';
                _showNotice(
                  'Gün ${reward.dayNumber} Sandığı Açıldı',
                  subtitle: '+${reward.coins} Akçe$extra',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
