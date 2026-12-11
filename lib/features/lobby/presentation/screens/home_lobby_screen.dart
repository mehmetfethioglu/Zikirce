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
import '../../../runner/domain/runner_3d_bridge_models.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../../runner/domain/runner_models.dart';
import '../../../runner/domain/runner_predator_catalog.dart';
import '../../../runner/presentation/medrese_directory_sheet.dart';
import '../../../runner/presentation/runner_3d_webview.dart';
import '../../../runner/presentation/runner_lobby_world.dart';
import '../../../stats/presentation/screens/settings_screen.dart';
import '../../../stats/presentation/screens/stats_screen.dart';
import '../../../stats/presentation/widgets/divan_league_card.dart';
import '../../../stats/presentation/widgets/profile_leaderboard_card.dart';
import '../../../stats/presentation/widgets/solved_quotes_sheet.dart';
import '../../domain/medrese_catalog.dart';
import '../../domain/medrese_library_models.dart';
import '../../world_25d/lobby_island_state.dart';
import '../widgets/daily_rituals_strip.dart';
import '../widgets/isometric_home_hud.dart';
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
    return _RunnerLobbyHost(state: state);
  }
}

class _RunnerLobbyHost extends ConsumerStatefulWidget {
  const _RunnerLobbyHost({required this.state});

  final ProgressState state;

  @override
  ConsumerState<_RunnerLobbyHost> createState() => _RunnerLobbyHostState();
}

class _RunnerLobbyHostState extends ConsumerState<_RunnerLobbyHost> {
  final Runner3dBridgeHandle _bridgeHandle = Runner3dBridgeHandle();
  final StreamController<MedreseLibraryBridgeEvent> _libraryEvents =
      StreamController<MedreseLibraryBridgeEvent>.broadcast();

  LobbyIslandState _islandState = const LobbyIslandState.stats();
  Timer? _noticeTimer;
  bool _checkedReleaseNotes = false;
  bool _isRunActive = false;
  String? _activeLibraryPackId;
  bool _runnerFallback2d = false;
  Runner3dHudSnapshot? _liveHud;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nick = ref.read(playerNicknameProvider);
      _showNotice(
        'Hoş geldin, $nick!',
        subtitle: 'Koşuya çık, altınları kap, Medreseye sığın',
      );
      ref.read(telemetryServiceProvider).track('app_open');
      _maybeShowReleaseNotes();
    });
  }

  @override
  void didUpdateWidget(covariant _RunnerLobbyHost oldWidget) {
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
    unawaited(_libraryEvents.close());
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

    if (packs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final activeIdx = packs.indexWhere((p) => p.id == progress.selectedPackId);
    final packIndex = activeIdx >= 0 ? activeIdx : 0;
    final activePack = packs[packIndex];
    final activeSpec = MedreseCatalog.forPack(activePack, index: packIndex);
    final economy = ref.watch(runnerEconomyControllerProvider);
    final live = _liveHud;
    final coinsNow = _isRunActive ? (live?.coinsCollected ?? 0) : 0;
    final liveBonus = (economy.sessionBonusTimeSeconds + coinsNow)
        .clamp(0, RunnerEconomyState.maxSessionBonusSeconds);
    final dist = _isRunActive ? (live?.distanceMeters ?? 0) : economy.totalRunMeters;
    final cumulativeDist =
        (_isRunActive ? economy.totalRunMeters + dist : economy.totalRunMeters)
            .toDouble();
    final activePred = _isRunActive && live != null
        ? live.activePredator
        : PredatorCatalog.activeForDistance(cumulativeDist);
    final nextPred = PredatorCatalog.nextPredatorInfo(cumulativeDist);
    final remSecs = _isRunActive
        ? (live?.remainingRunSeconds ?? economy.effectiveNextRunSeconds)
        : economy.effectiveNextRunSeconds;
    final runnerTelemetry = LobbyRunnerTelemetry(
      distanceMeters: dist,
      remainingRunSeconds: remSecs,
      sessionBonusSeconds: liveBonus,
      maxSessionBonusSeconds: RunnerEconomyState.maxSessionBonusSeconds,
      isLowTime: _isRunActive && remSecs <= 9,
      predatorName: activePred.name,
      nextPredatorName: nextPred.next.name,
      metersToNextPredator: nextPred.metersRemaining,
      warningText: activePred.warningText,
      isSanctuaryApproaching:
          _isRunActive && live?.phase == RunnerPhase.sanctuaryApproaching,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: RunnerLobbyWorld(
            activeSpec: activeSpec,
            bridgeHandle: _bridgeHandle,
            hideRunnerHud: _activeLibraryPackId != null,
            showTopMetricsBar: false,
            onLiveHudChanged: (snap) {
              if (mounted) setState(() => _liveHud = snap);
            },
            onLibraryEvent: _libraryEvents.add,
            onFallback2dChanged: (fallback) {
              if (mounted) setState(() => _runnerFallback2d = fallback);
            },
            onEnterMedrese: () => _enterMedrese(context, activePack.id),
            onEnterDaily27: () => _enterDaily27(context),
            onRunActiveChanged: (active) {
              if (!mounted) return;
              if (active) _dismissIsland();
              setState(() => _isRunActive = active);
            },
          ),
        ),
        if (_activeLibraryPackId == null)
          Positioned.fill(
            child: SafeArea(
              child: IsometricHomeHud(
              nickname: nickname,
              progress: progress,
              todayKey: todayKey,
              islandState: _islandState,
              showBottomActions: !_isRunActive,
              onAvatarTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StatsScreen()),
              ),
              onOpenQuests: () => _openQuests(context, progress, todayKey),
              onOpenAtelier: () => _openAtelier(context),
              onOpenRituals: () => _openRitualsSheet(context, progress, controller, todayKey),
              onOpenSolvedQuotes: () => _openSolvedQuotes(context, ref, progress),
              onOpenMedreses: () => showMedreseDirectorySheet(
                context: context,
                packs: packs,
                progress: progress,
                isPlusActive: isPlusActive,
                levelsForPack: levelRepo.levelsInPack,
                onSelect: (pack, spec, unlocked) {
                  if (unlocked) {
                    unawaited(controller.selectPack(pack.id, bypassLock: isPlusActive));
                    unawaited(_enterMedrese(context, pack.id));
                  } else {
                    showLockedMedreseSheet(
                      context: context,
                      pack: pack,
                      spec: spec,
                      playerCoins: progress.coins,
                      quoteCount: levelRepo.levelsInPack(pack.id).length,
                      onPurchase: () => controller.purchasePack(pack.id),
                      onOpenAtelier: () => _openAtelier(context),
                    );
                  }
                },
              ),
              onOpenChallenge: () => showChallengeShareSheet(context),
              onOpenLeaderboard: () => _openLeaderboardPopup(context, progress),
              onOpenSettings: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
              runnerTelemetry: runnerTelemetry,
              isRunActive: _isRunActive,
                onIslandAction: _dismissIsland,
                onIslandDismiss: _dismissIsland,
              ),
            ),
          ),
        if (_activeLibraryPackId != null)
          Positioned.fill(
            child: MedreseSessionsScreen(
              packId: _activeLibraryPackId!,
              embeddedIn3dStage: true,
              bridgeHandle: _bridgeHandle,
              libraryEvents: _libraryEvents.stream,
              onExit: _exitMedreseLibrary,
              onSessionActiveChanged: (active) => _bridgeHandle.setPaused(active),
            ),
          ),
      ],
    );
  }

  Future<void> _enterMedrese(BuildContext context, String packId) async {
    final use3dStage = ref.read(runner3dEnabledProvider) && !_runnerFallback2d;
    if (use3dStage) {
      final levelRepo = ref.read(levelRepositoryProvider);
      final progress = ref.read(progressControllerProvider).progress;
      final isPlus = ref.read(monetizationControllerProvider).entitlement.isPlusActive;
      final bonus = ref.read(runnerEconomyControllerProvider).sessionBonusTimeSeconds;
      final payload = MedreseLibraryPayload.fromState(
        packs: levelRepo.packs,
        progress: progress,
        isPlusActive: isPlus,
        levelsForPack: levelRepo.levelsInPack,
        focusedPackId: packId,
        runnerBonusSeconds: bonus,
      );
      _bridgeHandle.enterMedreseLibrary(payload.toJsonString());
      setState(() => _activeLibraryPackId = packId);
      return;
    }

    await Navigator.of(context).push(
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

  void _exitMedreseLibrary() {
    _bridgeHandle.exitMedreseLibrary();
    setState(() => _activeLibraryPackId = null);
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
