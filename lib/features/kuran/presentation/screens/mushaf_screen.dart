import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/mushaf_session_repository.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../data/tilavet_secdesi_pending_repository.dart';
import '../../providers/kuran_providers.dart';
import '../../providers/tilavet_secdesi_provider.dart';
import '../../providers/tilavet_secdesi_session_tracker.dart';
import '../widgets/mushaf_app_bar.dart';
import '../widgets/mushaf_audio_page_sync_helper.dart';
import '../widgets/mushaf_exit_dialogs.dart';
import '../widgets/mushaf_hatim_auto_saver.dart';
import '../widgets/mushaf_page_navigation_controller.dart';
import '../widgets/mushaf_page_widget.dart';
import '../widgets/mushaf_screen_body.dart';
import '../widgets/mushaf_session_coordinator.dart';
import '../widgets/mushaf_surah_completion_sheet.dart';
import '../widgets/tilavet_secdesi_prompt_coordinator.dart';

class MushafScreen extends ConsumerStatefulWidget {
  final int initialPage;
  final Hatim? activeHatim;
  final SureItem? targetSurah;
  final String? streakKey;
  final bool initialMealOnlyMode;
  final MushafReadingMode? initialReadingMode;

  const MushafScreen({
    super.key,
    this.initialPage = 1,
    this.activeHatim,
    this.targetSurah,
    this.streakKey,
    this.initialMealOnlyMode = false,
    this.initialReadingMode,
  });

  static int spreadIndexForPage(int page) =>
      MushafPageNavigationController.spreadIndexForPage(page);

  static int rightPageForSpread(int spreadIndex) =>
      MushafPageNavigationController.rightPageForSpread(spreadIndex);

  static int? leftPageForSpread(int spreadIndex) =>
      MushafPageNavigationController.leftPageForSpread(spreadIndex);

  @override
  ConsumerState<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends ConsumerState<MushafScreen>
    with WidgetsBindingObserver {
  late final MushafPageNavigationController _nav;
  late final FocusNode _focusNode;
  int _startPage = 1;
  int _latestPage = 1;
  bool _hasMarkedAsRead = false;
  late MushafReadingMode _readingMode;
  final Set<int> _completedSurahIdsInSession = <int>{};
  late final TilavetSecdesiSessionTracker _secdeTracker;
  final MushafAudioPageSyncController _audioPageSync = MushafAudioPageSyncController();
  bool _dismissedBannerForCurrentPage = false;
  int? _lastBannerPage;
  bool _showDebtReminderBanner = false;
  bool _hideReadBanner = false;
  bool _hasCompletedActiveHatimInSession = false;
  bool _preferTwoPageSpread = true;
  Timer? _hideReadBannerTimer;
  Timer? _debtReminderTimer;
  MushafHatimAutoSaver? _hatimAutoSaver;
  late final KuranAudioNotifier _audioNotifier;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioNotifier = ref.read(kuranAudioNotifierProvider.notifier);
    _readingMode = widget.initialReadingMode ??
        (widget.initialMealOnlyMode
            ? MushafReadingMode.mealOnly
            : MushafReadingMode.mushaf);
    _focusNode = FocusNode();
    final isTv = ref.read(isTvModeProvider);
    final startPage = ref.read(currentMushafPageProvider);
    final targetPage = widget.initialPage > 0 ? widget.initialPage : startPage;
    _startPage = targetPage.clamp(1, 605);
    _latestPage = _startPage;
    _initHatimAutoSaver();
    _nav = MushafPageNavigationController(initialPage: _startPage);
    _secdeTracker = TilavetSecdesiSessionTracker(
      repository: ref.read(tilavetSecdesiPendingRepositoryProvider),
      sessionId: ref.read(activeSessionProvider).id,
      source: 'mushaf',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(CloudSyncEngine.instance.pullAndMerge(ref, isBackground: true));
      final clampedInitial = targetPage.clamp(1, 605);
      ref.read(currentMushafPageProvider.notifier).state = clampedInitial;
      unawaited(_saveIndependentMushafPage(clampedInitial, autoSaveHatim: false));
      if (ref.read(settingsProvider).isKeepScreenAwakeEnabled || isTv) {
        ScreenAwakeService.setKeepAwake(true);
      }
      unawaited(_initializeSecdeSessionAndRecovery());
      _scheduleInitialDebtReminder();
    });
  }

  void _initHatimAutoSaver() {
    if (widget.activeHatim == null) return;
    final hatim = widget.activeHatim!;
    final hatimNotifier = ref.read(hatimNotifierProvider);
    _hatimAutoSaver = MushafHatimAutoSaver(
      hatimId: hatim.id,
      hatimTotalPages: hatim.totalPages,
      initialCompletedPages: hatim.completedPages,
      onPersistProgress: (hatimId, targetPage) => hatimNotifier
          .updateHatimPageProgress(hatimId: hatimId, targetPage: targetPage),
      onProgressPersisted: () => CloudSyncEngine.instance
          .triggerDebouncedSync(null, delay: const Duration(seconds: 2)),
    );
  }

  Future<void> _initializeSecdeSessionAndRecovery() async {
    final initialVisible = _nav.visiblePagesForPage(_startPage);
    if (!ref.read(isTvModeProvider) && mounted) {
      await recoverPendingSecdeSession(
        context: context,
        ref: ref,
        tracker: _secdeTracker,
        currentVisiblePages: initialVisible,
        isMounted: () => mounted,
      );
    }
    if (!mounted) return;
    _syncSecdeForVisiblePages(
      _nav.visiblePagesForPage(ref.read(currentMushafPageProvider)),
    );
  }

  void _scheduleInitialDebtReminder() {
    final initialDebt = ref.read(tilavetSecdesiDebtProvider);
    if (initialDebt <= 0 || TilavetSecdesiData.isSecdePage(_startPage)) return;
    if (mounted) setState(() => _showDebtReminderBanner = true);
    _debtReminderTimer?.cancel();
    _debtReminderTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && _showDebtReminderBanner) {
        setState(() => _showDebtReminderBanner = false);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_hatimAutoSaver?.flushImmediate(_latestPage));
      unawaited(_secdeTracker.persistNow());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_hatimAutoSaver?.flushImmediate(_latestPage));
    unawaited(_secdeTracker.persistNow());
    _hatimAutoSaver?.dispose();
    _secdeTracker.dispose();
    _hideReadBannerTimer?.cancel();
    _debtReminderTimer?.cancel();
    _focusNode.dispose();
    _nav.dispose();
    unawaited(
      Future<void>(() {
        CloudSyncEngine.instance
            .triggerDebouncedSync(null, delay: const Duration(seconds: 1));
      }),
    );
    if (_audioNotifier.mounted) {
      unawaited(_audioNotifier.stop());
    }
    super.dispose();
  }

  Future<void> _saveIndependentMushafPage(int page, {bool autoSaveHatim = true}) async {
    final safePage = page.clamp(1, 605);
    _latestPage = safePage;
    if (autoSaveHatim) _hatimAutoSaver?.scheduleForPage(safePage);
    unawaited(ref.read(islamicBookshelfProvider.notifier).syncMushafPage(safePage));
    await ref.read(mushafSessionRepositoryProvider).saveIndependentLastPage(safePage);
  }

  void _jumpToMushafPage(int targetPage) {
    _applyManualNavigation(_nav.jumpToPage(targetPage));
  }

  void _turnPage(int delta) {
    final nextPage = _nav.turnPage(
      delta: delta,
      currentPage: ref.read(currentMushafPageProvider),
    );
    if (nextPage != null) _applyManualNavigation(nextPage);
  }

  Future<void> _completeActiveHatimAndShowDua() async {
    final completed = await completeMushafHatimAndShowDua(
      context: context,
      ref: ref,
      activeHatim: widget.activeHatim,
      hasCompletedInSession: _hasCompletedActiveHatimInSession,
      hatimAutoSaver: _hatimAutoSaver,
      isMounted: () => mounted,
    );
    if (mounted && completed != _hasCompletedActiveHatimInSession) {
      setState(() => _hasCompletedActiveHatimInSession = completed);
    }
  }

  Future<void> _handleExit() async {
    if (_isExiting) return;
    _isExiting = true;
    final currentRoute = ModalRoute.of(context);
    try {
      _hasCompletedActiveHatimInSession = await handleMushafScreenExit(
        context: context,
        ref: ref,
        activeHatim: widget.activeHatim,
        startPage: _startPage,
        currentPage: ref.read(currentMushafPageProvider),
        hasCompletedActiveHatimInSession: _hasCompletedActiveHatimInSession,
        hatimAutoSaver: _hatimAutoSaver,
        secdeTracker: _secdeTracker,
        saveIndependentPage: (p) => _saveIndependentMushafPage(p),
        isMounted: () => mounted,
        expectedRoute: currentRoute,
      );
    } finally {
      if (mounted && (currentRoute == null || currentRoute.isCurrent)) {
        _isExiting = false;
      }
    }
  }

  Future<void> _handleSurahCompleted(SureItem surah) async {
    await promptCustomBadgeForSurahIfNeeded(
      context: context,
      ref: ref,
      surah: surah,
      isMounted: () => mounted,
    );
    if (!mounted) return;
    setState(() {
      _hasMarkedAsRead = true;
      _completedSurahIdsInSession.add(surah.id);
    });
    HapticService.targetReached();
    final result = await ref
        .read(gamificationNotifierProvider)
        .recordSurahReadingCompleted(surah: surah, streakKey: widget.streakKey);
    if (!mounted) return;
    await showMushafSurahCompletionSheet(
      context: context,
      surahName: surah.name,
      result: result,
      onCompleteAndExit: () async {
        if (_isExiting) return;
        _isExiting = true;
        final currentRoute = ModalRoute.of(context);
        try {
          await promptMushafSecdeDebtIfNeeded(
            context: context,
            ref: ref,
            secdeTracker: _secdeTracker,
            isMounted: () => mounted,
          );
          if (mounted) {
            safePopOrGo(
              context,
              fallbackLocation: '/kuran',
              expectedRoute: currentRoute,
            );
          }
        } finally {
          if (mounted && (currentRoute == null || currentRoute.isCurrent)) {
            _isExiting = false;
          }
        }
      },
    );
    if (mounted) {
      _hideReadBannerTimer?.cancel();
      _hideReadBannerTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _hideReadBanner = true);
      });
    }
  }

  void _applyManualNavigation(int page) {
    if (_hideReadBanner) _hideReadBanner = false;
    ref.read(currentMushafPageProvider.notifier).state = page;
    unawaited(_saveIndependentMushafPage(page));
    final visible = _nav.visiblePagesForPage(page);
    _syncSecdeForVisiblePages(visible);
    final audio = ref.read(kuranAudioNotifierProvider);
    if (audio.isBarVisible && audio.currentPageId != null) {
      ref.read(kuranAudioNotifierProvider.notifier).setAutoFollowEnabled(visible.contains(audio.currentPageId));
    }
  }

  void _onSpreadPageChanged(int spreadIndex) {
    if (!_audioPageSync.isProgrammaticSync) {
      _applyManualNavigation(MushafScreen.rightPageForSpread(spreadIndex));
    }
  }

  void _onSinglePageChanged(int pageIndex) {
    if (!_audioPageSync.isProgrammaticSync) _applyManualNavigation(pageIndex + 1);
  }

  void _syncSecdeForVisiblePages(List<int> visiblePages) {
    _secdeTracker.onVisiblePagesChanged(visiblePages);
    final secdePage = visiblePages.where(TilavetSecdesiData.isSecdePage).firstOrNull;
    if (secdePage != null && _lastBannerPage != secdePage) {
      _debtReminderTimer?.cancel();
      setState(() { _lastBannerPage = secdePage; _dismissedBannerForCurrentPage = false; _showDebtReminderBanner = false; });
    }
  }

  void _cycleTvReadingMode() {
    setState(() {
      _readingMode = switch (_readingMode) {
        MushafReadingMode.mushaf => MushafReadingMode.ayatAndMeal,
        MushafReadingMode.ayatAndMeal => MushafReadingMode.mealOnly,
        MushafReadingMode.mealOnly || MushafReadingMode.tafseer => MushafReadingMode.mushaf,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = ref.watch(currentMushafPageProvider);
    final pageAsync = ref.watch(quranPageDataProvider(currentPage));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final layout = FoldableLayoutInfo.of(context);
    final isTvMode = ref.watch(isTvModeProvider);
    final canUseTwoPageSpread = !isTvMode && layout.supportsTwoPageSpread;
    final isTwoPageSpread = canUseTwoPageSpread && _preferTwoPageSpread;
    _nav.syncLayoutMode(
      isTwoPageSpread: isTwoPageSpread,
      currentPage: currentPage,
      readCurrentPage: () => ref.read(currentMushafPageProvider),
      isMounted: () => mounted,
    );
    ref.listen<KuranAudioState>(kuranAudioNotifierProvider, (prev, next) {
      _audioPageSync.handleAudioStateChange(
        prev: prev, next: next, currentPage: currentPage, isTwoPageSpread: isTwoPageSpread,
        pageController: _nav.pageController, spreadPageController: _nav.spreadPageController,
        onActivePageUpdated: (p) {
          if (_hideReadBanner) _hideReadBanner = false;
          ref.read(currentMushafPageProvider.notifier).state = p;
          unawaited(_saveIndependentMushafPage(p));
          _syncSecdeForVisiblePages(_nav.visiblePagesForPage(p));
        },
        onAudioVerseReached: (s, a) => _secdeTracker.onAudioVerseReached(surahId: s, ayahId: a),
      );
    });
    final activeSpread = MushafScreen.spreadIndexForPage(currentPage);
    final rightPage = MushafScreen.rightPageForSpread(activeSpread);
    final leftPage = MushafScreen.leftPageForSpread(activeSpread);
    final visiblePages = isTwoPageSpread ? <int>[rightPage, if (leftPage != null) leftPage] : <int>[currentPage];
    final effectiveSurah = detectSurahOnVisiblePages(
      ref: ref, targetSurah: widget.targetSurah,
      visiblePages: visiblePages, currentPage: currentPage, currentPageAsync: pageAsync,
    );
    final isSurahEnd = isVisibleSurahEnd(
      ref: ref, effectiveSurah: effectiveSurah,
      visiblePages: visiblePages, currentPage: currentPage, currentPageAsync: pageAsync,
    );
    final isMarkedAsRead = effectiveSurah != null &&
        (_completedSurahIdsInSession.contains(effectiveSurah.id) ||
            (widget.targetSurah?.id == effectiveSurah.id && _hasMarkedAsRead));
    final activeSecde = visiblePages.map(TilavetSecdesiData.getSecdeForPage).whereType<TilavetSecdeItem>().firstOrNull;
    final tilavetDebt = ref.watch(tilavetSecdesiDebtProvider);
    final goldColor = isDark ? AppColors.gold400 : const Color(0xFFB57D15);
    final scaffoldBg = isDark ? const Color(0xFF101216) : const Color(0xFFFBF8F1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async { if (!didPop) await _handleExit(); },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: MushafAppBar(
          pageAsync: pageAsync,
          pageSubtitle: isTwoPageSpread && leftPage != null ? 'Sayfa $rightPage – $leftPage / 605' : 'Sayfa $currentPage / 605',
          scaffoldBg: scaffoldBg, titleColor: isDark ? Colors.white : const Color(0xFF1E2B27),
          subtitleColor: isDark ? const Color(0xFF8A9BAE) : const Color(0xFF6B7280),
          iconColor: isDark ? Colors.white70 : const Color(0xFF1E2B27),
          goldColor: goldColor, isDark: isDark, isTvMode: isTvMode,
          isNarrowCoverScreen: layout.isNarrowCoverScreen, canUseTwoPageSpread: canUseTwoPageSpread,
          preferTwoPageSpread: _preferTwoPageSpread, readingMode: _readingMode,
          quranFontSize: ref.watch(quranFontSizeProvider), onExit: _handleExit,
          onToggleTwoPageSpread: () => setState(() => _preferTwoPageSpread = !_preferTwoPageSpread),
          onCycleTvReadingMode: _cycleTvReadingMode,
          onSelectReadingMode: (m) => setState(() => _readingMode = m),
          onOpenReadingSettings: () => QuranReadingSettingsModal.show(
            context, isDark: isDark,
            onOpenTafseerReader: () { if (mounted) setState(() => _readingMode = MushafReadingMode.tafseer); },
          ),
          onJumpToPage: _jumpToMushafPage,
          onOpenJumpToPageDialog: () => showMushafJumpToPageDialog(context: context, isDark: isDark, onJumpToPage: _jumpToMushafPage),
        ),
        body: MushafScreenBody(
          focusNode: _focusNode, pageController: _nav.pageController, spreadPageController: _nav.spreadPageController,
          currentPage: currentPage, visiblePages: visiblePages, isDark: isDark, isTvMode: isTvMode,
          isNarrowCoverScreen: layout.isNarrowCoverScreen, isTwoPageSpread: isTwoPageSpread,
          isAudioActive: ref.watch(kuranAudioNotifierProvider.select((s) => s.isBarVisible)),
          hasActiveHatim: widget.activeHatim != null, hasTargetSurah: widget.targetSurah != null,
          hasCompletedActiveHatimInSession: _hasCompletedActiveHatimInSession,
          hideReadBanner: _hideReadBanner, isMarkedAsRead: isMarkedAsRead, isSurahEnd: isSurahEnd,
          effectiveSurah: effectiveSurah, activeSecdeItem: activeSecde,
          showSecdePageBanner: activeSecde != null && !_dismissedBannerForCurrentPage,
          showDebtBanner: _showDebtReminderBanner && !isTvMode && activeSecde == null && tilavetDebt > 0,
          tilavetDebt: tilavetDebt, goldColor: goldColor, readingMode: _readingMode,
          rightPageForSpread: MushafScreen.rightPageForSpread, leftPageForSpread: MushafScreen.leftPageForSpread,
          onJumpToPage: _jumpToMushafPage, onSpreadChanged: _onSpreadPageChanged, onSinglePageChanged: _onSinglePageChanged,
          onGoToNextPage: () => _turnPage(1), onGoToPreviousPage: () => _turnPage(-1),
          onDismissSecdeBanner: () => setState(() => _dismissedBannerForCurrentPage = true),
          onDismissDebtBanner: () { _debtReminderTimer?.cancel(); setState(() => _showDebtReminderBanner = false); },
          onMarkSurahRead: _handleSurahCompleted, onOpenHatimDua: _completeActiveHatimAndShowDua,
        ),
      ),
    );
  }
}
