import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/ios_now_playing_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_tracking_scroll_helper.dart';
import '../../../../core/widgets/tv_focusable.dart';
import '../../../kuran/data/tilavet_secdesi_data.dart';
import '../../../kuran/data/tilavet_secdesi_pending_repository.dart';
import '../../../kuran/presentation/widgets/besmele_playback_banner.dart';
import '../../../kuran/presentation/widgets/desktop_mushaf_nav_button.dart';
import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../../kuran/presentation/widgets/tilavet_secdesi_floating_banner.dart';
import '../../../kuran/presentation/widgets/tilavet_secdesi_prompt_coordinator.dart';
import '../../../kuran/providers/tilavet_secdesi_session_tracker.dart';
import '../../domain/mukabele_playback_models.dart';
import '../../providers/hatim_providers.dart';
import '../../providers/mukabele_playback_controller.dart';
import '../widgets/hatim_duasi_modal.dart';
import '../widgets/mukabele_app_bar.dart';
import '../widgets/mukabele_ayah_list_view.dart';
import '../widgets/mukabele_bottom_bar.dart';
import '../widgets/mukabele_dialogs_and_overlays.dart';
import '../widgets/mukabele_juz_page_selector_sheet.dart';
import '../widgets/mukabele_mushaf_page_view.dart';
import '../widgets/mukabele_tv_audio_sync_sheet.dart';

/// Mukabele Hatim okuma ve takipli sesli dinleme ana ekranı.
class MukabeleHatimScreen extends ConsumerStatefulWidget {
  final Hatim? activeHatim;
  final int initialPage;
  final int? initialJuz;

  const MukabeleHatimScreen({
    super.key,
    this.activeHatim,
    this.initialPage = 1,
    this.initialJuz,
  });

  @override
  ConsumerState<MukabeleHatimScreen> createState() =>
      _MukabeleHatimScreenState();
}

class _MukabeleHatimScreenState extends ConsumerState<MukabeleHatimScreen>
    with WidgetsBindingObserver {
  late PageController _pageController;
  late final FocusNode _focusNode;
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  final GlobalKey _activeWordKey = GlobalKey();

  bool _isMushafView = true;
  bool _isMealOnlyView = false;
  late final TilavetSecdesiSessionTracker _secdeTracker;
  bool _dismissedBannerForCurrentPage = false;
  int? _lastBannerPage;
  bool _isExiting = false;

  late final MukabelePlaybackController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _secdeTracker = TilavetSecdesiSessionTracker(
      repository: ref.read(tilavetSecdesiPendingRepositoryProvider),
      sessionId: ref.read(activeSessionProvider).id,
      source: 'mukabele',
    );
    _controller = MukabelePlaybackController(
      ref: ref,
      activeHatim: widget.activeHatim,
      initialPage: widget.initialPage,
      initialJuz: widget.initialJuz,
      onScrollToActiveWord: _scrollToActiveWord,
      onScrollToActiveVerse: _scrollToActiveVerse,
      onSyncPageController: _syncPageController,
      onPageLoaded: _handlePageLoadedForUi,
      onJuzCompleted: (juzNo) {
        if (mounted) showMukabeleJuzCompletedDialog(context, juzNo);
      },
      onHatimCompleted: _showHatimCompletedDialog,
      isMushafView: () => _isMushafView,
      isMealOnlyView: () => _isMealOnlyView,
      parsePureWords: (text) =>
          QuranAyahWordParser.parse(text).map((w) => w.pureWord).toList(),
    )..addListener(_onControllerChanged);

    final startPage = _controller.state.currentPage;
    _pageController = PageController(initialPage: startPage - 1);
    _focusNode = FocusNode();
    IosNowPlayingService.setRemoteCommandCallback(_controller.handleRemoteCommand);
    unawaited(_controller.initialize());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeMukabeleSecdeRecovery(startPage));
    });
  }

  Future<void> _initializeMukabeleSecdeRecovery(int startPage) async {
    if (!ref.read(isTvModeProvider) && mounted) {
      await recoverPendingSecdeSession(
        context: context,
        ref: ref,
        tracker: _secdeTracker,
        currentVisiblePages: <int>[startPage],
        isMounted: () => mounted,
      );
    }
    if (mounted) {
      _secdeTracker.onVisiblePagesChanged(<int>[_controller.state.currentPage]);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_secdeTracker.persistNow());
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _syncPageController(int page, {required bool animate}) {
    if (!mounted) return;
    if (_pageController.hasClients) {
      if (animate) {
        _pageController.animateToPage(
          page - 1,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOutCubic,
        );
      } else {
        _pageController.jumpToPage(page - 1);
      }
    } else {
      _pageController.dispose();
      _pageController = PageController(initialPage: page - 1);
    }
  }

  void _handlePageLoadedForUi(int page) {
    if (!mounted) return;
    _verseKeys.clear();
    _secdeTracker.onVisiblePagesChanged(<int>[page]);
    if (TilavetSecdesiData.isSecdePage(page) && _lastBannerPage != page) {
      _lastBannerPage = page;
      _dismissedBannerForCurrentPage = false;
    }
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  void _scrollToActiveWord() {
    if (_isMushafView) return;
    final hasSecdeBanner =
        TilavetSecdesiData.getSecdeForPage(_controller.state.currentPage) != null &&
            !_dismissedBannerForCurrentPage;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      QuranTrackingScrollHelper.ensureContextVisibleInViewport(
        _activeWordKey.currentContext,
        topSafePadding: hasSecdeBanner ? 68.0 : 14.0,
        bottomSafePadding: 18.0,
        preferredAlignment: 0.26,
      );
    });
  }

  void _scrollToActiveVerse({required bool preferActiveWord}) {
    if (_isMushafView) return;
    final snap = _controller.state;
    final hasSecdeBanner =
        TilavetSecdesiData.getSecdeForPage(snap.currentPage) != null &&
            !_dismissedBannerForCurrentPage;
    QuranTrackingScrollHelper.scrollToVerseCard(
      scrollController: _scrollController,
      verseKeys: _verseKeys,
      targetIndex: snap.currentVerseIndex,
      totalCount: snap.pageVerses.length,
      activeWordKey: _activeWordKey,
      preferActiveWord: preferActiveWord,
      topSafePadding: hasSecdeBanner ? 68.0 : 14.0,
      bottomSafePadding: 18.0,
    );
  }

  Future<void> _showHatimCompletedDialog() async {
    if (!mounted) return;
    final completedHatim =
        widget.activeHatim ?? ref.read(activeMukabeleHatimProvider).valueOrNull;
    await HatimDuasiModal.show(
      context,
      completedHatim: completedHatim,
      isCompletionCelebration: true,
    );
  }

  Future<void> _handleExit() async {
    if (_isExiting) return;
    _isExiting = true;
    final route = ModalRoute.of(context);
    try {
      await handleMukabeleSecdeExitDialog(context: context, ref: ref, secdeTracker: _secdeTracker);
      _controller.resetExternalAudioOnExit();
      if (mounted) safePopOrGo(context, fallbackLocation: '/kuran', expectedRoute: route);
    } finally {
      if (mounted && (route == null || route.isCurrent)) _isExiting = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_secdeTracker.persistNow());
    _secdeTracker.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _focusNode.dispose();
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? const Color(0xFF101216) : const Color(0xFFFBF8F1);
    final titleColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final subtitleColor =
        isDark ? const Color(0xFF8A9BAE) : const Color(0xFF6B7280);
    final goldAccent = isDark ? AppColors.gold400 : const Color(0xFFB57D15);
    final bottomBarBg = isDark
        ? const Color(0xFF181B20).withValues(alpha: 0.96)
        : const Color(0xFFFFFDF8).withValues(alpha: 0.97);
    final isTvMode = ref.watch(isTvModeProvider);
    final snapshot = _controller.state;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _handleExit();
      },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: MukabeleAppBar(
          snapshot: snapshot,
          isTvMode: isTvMode,
          isDark: isDark,
          isMushafView: _isMushafView,
          isMealOnlyView: _isMealOnlyView,
          effectiveTvSyncOffsetMs: _controller.effectiveTvSyncOffsetMs(),
          scaffoldBg: scaffoldBg,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          goldAccent: goldAccent,
          onExit: _handleExit,
          onPreviousAyah: _controller.previousAyah,
          onNextAyah: _controller.nextAyah,
          onTogglePlayPause: _controller.togglePlayPause,
          onCycleSpeed: _controller.cyclePlaybackSpeed,
          onOpenTvSyncSheet: () => showMukabeleTvAudioSyncSheet(
            context: context,
            getEffectiveOffsetMs: _controller.effectiveTvSyncOffsetMs,
            getSavedOffsetMs: () => _controller.state.savedTvSyncOffsetMs,
            onSaveOffset: _controller.saveTvSyncOffsetMs,
          ),
          onCycleTvViewMode: () => setState(() {
            if (_isMushafView) {
              _isMushafView = false;
              _isMealOnlyView = false;
            } else if (!_isMealOnlyView) {
              _isMushafView = false;
              _isMealOnlyView = true;
            } else {
              _isMushafView = true;
              _isMealOnlyView = false;
            }
          }),
          onToggleMealOnlyView: () => setState(() {
            _isMealOnlyView = !_isMealOnlyView;
            if (_isMealOnlyView) _isMushafView = false;
          }),
          onToggleMushafView: () => setState(() {
            _isMushafView = !_isMushafView;
            if (_isMushafView) _isMealOnlyView = false;
          }),
          onOpenJuzSelector: () => showMukabeleJuzPageSelectorSheet(
            context: context,
            currentPage: snapshot.currentPage,
            onSelectPage: _controller.goToPage,
          ),
        ),
        body: TvRemoteNumberJumpWrapper(
          maxPage: 605,
          onJumpToPage: _controller.goToPage,
          child: Focus(
            focusNode: _focusNode,
            autofocus: true,
            onKeyEvent: (_, event) => handleMukabeleKeyEvent(
              event: event,
              currentPage: snapshot.currentPage,
              onGoToPage: _controller.goToPage,
              onTogglePlayPause: _controller.togglePlayPause,
              onPreviousAyah: _controller.previousAyah,
              onNextAyah: _controller.nextAyah,
            ),
            child: _MukabeleContentBody(
              snapshot: snapshot,
              controller: _controller,
              pageController: _pageController,
              scrollController: _scrollController,
              verseKeys: _verseKeys,
              activeWordKey: _activeWordKey,
              isMushafView: _isMushafView,
              isMealOnlyView: _isMealOnlyView,
              dismissedBannerForCurrentPage: _dismissedBannerForCurrentPage,
              isTvMode: isTvMode,
              isDark: isDark,
              bottomBarBg: bottomBarBg,
              titleColor: titleColor,
              goldAccent: goldAccent,
              onDismissSecdeBanner: () =>
                  setState(() => _dismissedBannerForCurrentPage = true),
            ),
          ),
        ),
      ),
    );
  }
}

class _MukabeleContentBody extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final MukabelePlaybackController controller;
  final PageController pageController;
  final ScrollController scrollController;
  final Map<int, GlobalKey> verseKeys;
  final GlobalKey activeWordKey;
  final bool isMushafView;
  final bool isMealOnlyView;
  final bool dismissedBannerForCurrentPage;
  final bool isTvMode;
  final bool isDark;
  final Color bottomBarBg;
  final Color titleColor;
  final Color goldAccent;
  final VoidCallback onDismissSecdeBanner;

  const _MukabeleContentBody({
    required this.snapshot,
    required this.controller,
    required this.pageController,
    required this.scrollController,
    required this.verseKeys,
    required this.activeWordKey,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.dismissedBannerForCurrentPage,
    required this.isTvMode,
    required this.isDark,
    required this.bottomBarBg,
    required this.titleColor,
    required this.goldAccent,
    required this.onDismissSecdeBanner,
  });

  @override
  Widget build(BuildContext context) {
    final layout = FoldableLayoutInfo.of(context);
    final isTabletop = !isTvMode && layout.isTabletopPosture;
    final activeSecdeItem = TilavetSecdesiData.getSecdeForPage(snapshot.currentPage);
    final showSecdeBanner = activeSecdeItem != null && !dismissedBannerForCurrentPage;
    final bannerPad = layout.isNarrowCoverScreen ? 10.0 : 16.0;

    final topSecdeBanner = AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: showSecdeBanner
          ? TilavetSecdesiFloatingBanner(
              key: ValueKey('mukabele_secde_banner_${activeSecdeItem.no}'),
              secdeItem: activeSecdeItem,
              padding: EdgeInsets.fromLTRB(bannerPad, 4, bannerPad, 4),
              onDismiss: onDismissSecdeBanner,
            )
          : const SizedBox.shrink(),
    );

    final readerPane = isMushafView
        ? MukabeleMushafPageView(
            pageController: pageController,
            currentPage: snapshot.currentPage,
            pageVerses: snapshot.pageVerses,
            onPageChanged: controller.goToPage,
            onWordTapped: controller.onWordTapped,
            onAyahTapped: controller.playVerse,
          )
        : MukabeleAyahListView(
            scrollController: scrollController,
            snapshot: snapshot,
            verseKeys: verseKeys,
            activeWordKey: activeWordKey,
            isMealOnlyView: isMealOnlyView,
            onWordTapped: controller.onWordTapped,
            onAyahTapped: controller.playVerse,
          );

    final bottomBar = MukabeleBottomBar(
      snapshot: snapshot,
      isMushafView: isMushafView,
      backgroundColor: bottomBarBg,
      titleColor: titleColor,
      goldColor: goldAccent,
      isDark: isDark,
      onTogglePlayPause: controller.togglePlayPause,
      onPreviousAyah: controller.previousAyah,
      onNextAyah: controller.nextAyah,
      onCyclePlaybackSpeed: controller.cyclePlaybackSpeed,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (isTabletop)
          Positioned.fill(
            child: FoldableTwoPane(
              key: const Key('mukabele_tabletop_two_pane'),
              axis: FoldableSplitAxis.vertical,
              paneSpacing: 10.0,
              minVerticalPaneHeight: 130.0,
              startPane: snapshot.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(children: [topSecdeBanner, Expanded(child: readerPane)]),
              endPane: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (snapshot.isPlayingBesmele) const BesmelePlaybackBanner(),
                      bottomBar,
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          Positioned.fill(
            bottom: isTvMode ? 0 : (110 + MediaQuery.of(context).padding.bottom),
            child: snapshot.isLoading
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      if (snapshot.isPlayingBesmele && !isTvMode)
                        const BesmelePlaybackBanner(),
                      topSecdeBanner,
                      Expanded(child: readerPane),
                    ],
                  ),
          ),
        if (snapshot.isPageTransitioning && snapshot.transitionBannerText != null)
          MukabeleTransitionBanner(
            isVisible: snapshot.isPageTransitioning,
            text: snapshot.transitionBannerText!,
            isTvMode: isTvMode,
          ),
        if (isDesktopMushafPlatform || isTvMode)
          MukabeleSideNavOverlay(
            currentPage: snapshot.currentPage,
            isTvMode: isTvMode,
            isDark: isDark,
            onGoToPage: controller.goToPage,
          ),
        if (!isTvMode && !isTabletop)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.of(context).padding.bottom,
            child: bottomBar,
          ),
      ],
    );
  }
}
