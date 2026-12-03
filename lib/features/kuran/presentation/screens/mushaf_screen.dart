import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../hatim/providers/hatim_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/mushaf_session_repository.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import '../../providers/tilavet_secdesi_provider.dart';
import '../widgets/mushaf_app_bar.dart';
import '../widgets/mushaf_exit_dialogs.dart';
import '../widgets/mushaf_hatim_auto_saver.dart';
import '../widgets/mushaf_page_widget.dart';
import '../widgets/mushaf_screen_body.dart';
import '../widgets/mushaf_session_coordinator.dart';
import '../widgets/mushaf_surah_completion_sheet.dart';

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

  static int spreadIndexForPage(int page) => (page.clamp(1, 605) - 1) ~/ 2;
  static int rightPageForSpread(int spreadIndex) =>
      spreadIndex.clamp(0, 302) * 2 + 1;

  static int? leftPageForSpread(int spreadIndex) {
    final left = rightPageForSpread(spreadIndex) + 1;
    return left <= 605 ? left : null;
  }

  @override
  ConsumerState<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends ConsumerState<MushafScreen>
    with WidgetsBindingObserver {
  late PageController _pageController;
  late PageController _spreadPageController;
  late final FocusNode _focusNode;
  int _startPage = 1;
  int _latestPage = 1;
  bool _hasMarkedAsRead = false;
  late MushafReadingMode _readingMode;
  final Set<int> _completedSurahIdsInSession = <int>{};
  final Set<int> _encounteredSecdePages = <int>{};
  bool _dismissedBannerForCurrentPage = false;
  int? _lastBannerPage;
  bool _showDebtReminderBanner = false;
  bool _hideReadBanner = false;
  bool _hasCompletedActiveHatimInSession = false;
  bool _preferTwoPageSpread = true;
  bool _isCurrentlyTwoPageSpread = false;
  bool _hasInitializedLayoutMode = false;
  Timer? _hideReadBannerTimer;
  Timer? _debtReminderTimer;
  MushafHatimAutoSaver? _hatimAutoSaver;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    if (widget.activeHatim != null) {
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
    _pageController = PageController(initialPage: _startPage - 1);
    _spreadPageController = PageController(
      initialPage: MushafScreen.spreadIndexForPage(_startPage),
    );
    if (TilavetSecdesiData.isSecdePage(_startPage)) {
      _encounteredSecdePages.add(_startPage);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(CloudSyncEngine.instance.pullAndMerge(ref, isBackground: true));
      final clampedInitial = targetPage.clamp(1, 605);
      ref.read(currentMushafPageProvider.notifier).state = clampedInitial;
      unawaited(_saveIndependentMushafPage(clampedInitial, autoSaveHatim: false));
      if (ref.read(settingsProvider).isKeepScreenAwakeEnabled || isTv) {
        ScreenAwakeService.setKeepAwake(true);
      }
      _scheduleInitialDebtReminder();
    });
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
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_hatimAutoSaver?.flushImmediate(_latestPage));
    _hatimAutoSaver?.dispose();
    _hideReadBannerTimer?.cancel();
    _debtReminderTimer?.cancel();
    _focusNode.dispose();
    _pageController.dispose();
    _spreadPageController.dispose();
    CloudSyncEngine.instance
        .triggerDebouncedSync(null, delay: const Duration(seconds: 1));
    try {
      ref.read(kuranAudioNotifierProvider.notifier).stop();
    } catch (e) {
      debugPrint('[mushaf_screen.dart] suppressed error: $e');
    }
    super.dispose();
  }

  Future<void> _saveIndependentMushafPage(
    int page, {
    bool autoSaveHatim = true,
  }) async {
    final safePage = page.clamp(1, 605);
    _latestPage = safePage;
    if (autoSaveHatim) _hatimAutoSaver?.scheduleForPage(safePage);
    unawaited(
      ref.read(islamicBookshelfProvider.notifier).syncMushafPage(safePage),
    );
    await ref.read(mushafSessionRepositoryProvider).saveIndependentLastPage(safePage);
  }

  void _jumpToMushafPage(int targetPage) {
    final target = targetPage.clamp(1, 605);
    ref.read(currentMushafPageProvider.notifier).state = target;
    unawaited(_saveIndependentMushafPage(target));
    if (_pageController.hasClients) _pageController.jumpToPage(target - 1);
    if (_spreadPageController.hasClients) {
      _spreadPageController.jumpToPage(MushafScreen.spreadIndexForPage(target));
    }
  }

  void _turnPage(int delta) {
    final currentPage = ref.read(currentMushafPageProvider);
    if (_isCurrentlyTwoPageSpread) {
      final spread = MushafScreen.spreadIndexForPage(currentPage);
      final targetSpread = spread + delta;
      if (targetSpread < 0 || targetSpread > 302) return;
      final targetPage = MushafScreen.rightPageForSpread(targetSpread);
      ref.read(currentMushafPageProvider.notifier).state = targetPage;
      unawaited(_saveIndependentMushafPage(targetPage));
      if (_spreadPageController.hasClients) {
        _spreadPageController.animateToPage(
          targetSpread,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
        );
      }
      return;
    }
    final next = currentPage + delta;
    if (next < 1 || next > 605) return;
    ref.read(currentMushafPageProvider.notifier).state = next;
    unawaited(_saveIndependentMushafPage(next));
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        next - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _completeActiveHatimAndShowDua() async {
    final hatim = widget.activeHatim;
    if (hatim == null) {
      await HatimDuasiModal.show(context);
      return;
    }
    if (!_hasCompletedActiveHatimInSession) {
      final targetPages = hatim.totalPages > 0 ? hatim.totalPages : 605;
      try {
        await ref.read(hatimNotifierProvider).updateHatimPageProgress(
              hatimId: hatim.id,
              targetPage: targetPages,
            );
        _hatimAutoSaver?.markCompleted();
        if (mounted) setState(() => _hasCompletedActiveHatimInSession = true);
      } catch (e) {
        debugPrint('[_MushafScreenState] completeActiveHatim error: $e');
      }
    }
    if (mounted) {
      await HatimDuasiModal.show(
        context,
        completedHatim: hatim,
        isCompletionCelebration: true,
      );
    }
  }

  Future<void> _handleExit() async {
    final currentPage = ref.read(currentMushafPageProvider);
    if (ref.read(isTvModeProvider)) {
      await _saveIndependentMushafPage(currentPage);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final hatim = widget.activeHatim;
    if (hatim != null) {
      if (!_hasCompletedActiveHatimInSession) {
        await _hatimAutoSaver?.flushImmediate(currentPage);
        final didAdvance = (_hatimAutoSaver?.hasSavedProgressInSession ?? false) ||
            currentPage > _startPage;
        if (!mounted) return;
        final completed = await saveMushafHatimProgressOnExit(
          context: context,
          ref: ref,
          hatimId: hatim.id,
          hatimTotalPages: hatim.totalPages,
          hatimTitle: hatim.title,
          activeHatim: hatim,
          currentPage: currentPage,
          isMounted: () => mounted,
          alreadyAutoSaved: _hatimAutoSaver != null,
          didAdvanceInSession: didAdvance,
        );
        if (completed) {
          _hasCompletedActiveHatimInSession = true;
          _hatimAutoSaver?.markCompleted();
        }
      }
    } else {
      final delta = (currentPage - _startPage).clamp(0, 605);
      if (delta > 0) {
        await recordMushafFreeReadingProgress(ref: ref, delta: delta);
      }
    }
    if (!mounted) return;
    await promptMushafSecdeDebtIfNeeded(
      context: context,
      ref: ref,
      encounteredSecdePages: _encounteredSecdePages,
      isMounted: () => mounted,
    );
    if (mounted) Navigator.of(context).pop();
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
        await promptMushafSecdeDebtIfNeeded(
          context: context,
          ref: ref,
          encounteredSecdePages: _encounteredSecdePages,
          isMounted: () => mounted,
        );
        if (mounted) Navigator.of(context).pop();
      },
    );
    if (mounted) {
      _hideReadBannerTimer?.cancel();
      _hideReadBannerTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _hideReadBanner = true);
      });
    }
  }

  void _syncLayoutModePageControllers(bool isTwoPageSpread, int currentPage) {
    if (!_hasInitializedLayoutMode) {
      _hasInitializedLayoutMode = true;
      _isCurrentlyTwoPageSpread = isTwoPageSpread;
      return;
    }
    if (_isCurrentlyTwoPageSpread == isTwoPageSpread) return;
    _isCurrentlyTwoPageSpread = isTwoPageSpread;
    final pageNow = currentPage.clamp(1, 605);
    if (isTwoPageSpread && !_spreadPageController.hasClients) {
      _spreadPageController.dispose();
      _spreadPageController = PageController(
        initialPage: MushafScreen.spreadIndexForPage(pageNow),
      );
    } else if (!isTwoPageSpread && !_pageController.hasClients) {
      _pageController.dispose();
      _pageController = PageController(initialPage: pageNow - 1);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final activePage = ref.read(currentMushafPageProvider).clamp(1, 605);
        if (isTwoPageSpread && _spreadPageController.hasClients) {
          _spreadPageController.jumpToPage(MushafScreen.spreadIndexForPage(activePage));
        } else if (!isTwoPageSpread && _pageController.hasClients) {
          _pageController.jumpToPage(activePage - 1);
        }
      });
    }
  }

  void _onSpreadPageChanged(int spreadIndex) {
    final newRight = MushafScreen.rightPageForSpread(spreadIndex);
    final newLeft = MushafScreen.leftPageForSpread(spreadIndex);
    if (_hideReadBanner) _hideReadBanner = false;
    ref.read(currentMushafPageProvider.notifier).state = newRight;
    unawaited(_saveIndependentMushafPage(newRight));
    final secdePage = TilavetSecdesiData.isSecdePage(newRight)
        ? newRight
        : (newLeft != null && TilavetSecdesiData.isSecdePage(newLeft)
            ? newLeft
            : null);
    if (secdePage != null) _handleEncounteredSecdePage(secdePage);
  }

  void _onSinglePageChanged(int pageIndex) {
    final newPage = pageIndex + 1;
    if (_hideReadBanner) _hideReadBanner = false;
    ref.read(currentMushafPageProvider.notifier).state = newPage;
    unawaited(_saveIndependentMushafPage(newPage));
    if (TilavetSecdesiData.isSecdePage(newPage)) {
      _handleEncounteredSecdePage(newPage);
    }
  }

  void _handleEncounteredSecdePage(int page) {
    _encounteredSecdePages.add(page);
    if (_lastBannerPage != page) {
      _debtReminderTimer?.cancel();
      setState(() {
        _lastBannerPage = page;
        _dismissedBannerForCurrentPage = false;
        _showDebtReminderBanner = false;
      });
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
    _syncLayoutModePageControllers(isTwoPageSpread, currentPage);

    final activeSpread = MushafScreen.spreadIndexForPage(currentPage);
    final rightPage = MushafScreen.rightPageForSpread(activeSpread);
    final leftPage = MushafScreen.leftPageForSpread(activeSpread);
    final visiblePages = isTwoPageSpread
        ? <int>[rightPage, if (leftPage != null) leftPage]
        : <int>[currentPage];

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
          pageSubtitle: isTwoPageSpread && leftPage != null
              ? 'Sayfa $rightPage – $leftPage / 605'
              : 'Sayfa $currentPage / 605',
          scaffoldBg: scaffoldBg,
          titleColor: isDark ? Colors.white : const Color(0xFF1E2B27),
          subtitleColor: isDark ? const Color(0xFF8A9BAE) : const Color(0xFF6B7280),
          iconColor: isDark ? Colors.white70 : const Color(0xFF1E2B27),
          goldColor: goldColor, isDark: isDark, isTvMode: isTvMode,
          isNarrowCoverScreen: layout.isNarrowCoverScreen,
          canUseTwoPageSpread: canUseTwoPageSpread,
          preferTwoPageSpread: _preferTwoPageSpread,
          readingMode: _readingMode,
          quranFontSize: ref.watch(quranFontSizeProvider),
          onExit: _handleExit,
          onToggleTwoPageSpread: () => setState(() => _preferTwoPageSpread = !_preferTwoPageSpread),
          onCycleTvReadingMode: _cycleTvReadingMode,
          onSelectReadingMode: (m) => setState(() => _readingMode = m),
          onOpenReadingSettings: () => QuranReadingSettingsModal.show(
            context, isDark: isDark,
            onOpenTafseerReader: () { if (mounted) setState(() => _readingMode = MushafReadingMode.tafseer); },
          ),
          onJumpToPage: _jumpToMushafPage,
          onOpenJumpToPageDialog: () => showMushafJumpToPageDialog(
            context: context, isDark: isDark, onJumpToPage: _jumpToMushafPage,
          ),
        ),
        body: MushafScreenBody(
          focusNode: _focusNode, pageController: _pageController, spreadPageController: _spreadPageController,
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
          onJumpToPage: _jumpToMushafPage, onSpreadChanged: _onSpreadPageChanged,
          onSinglePageChanged: _onSinglePageChanged,
          onGoToNextPage: () => _turnPage(1), onGoToPreviousPage: () => _turnPage(-1),
          onDismissSecdeBanner: () => setState(() => _dismissedBannerForCurrentPage = true),
          onDismissDebtBanner: () {
            _debtReminderTimer?.cancel();
            setState(() => _showDebtReminderBanner = false);
          },
          onMarkSurahRead: _handleSurahCompleted, onOpenHatimDua: _completeActiveHatimAndShowDua,
        ),
      ),
    );
  }
}
