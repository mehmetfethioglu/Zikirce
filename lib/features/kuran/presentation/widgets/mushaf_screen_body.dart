import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/widgets/tv_focusable.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'audio_sync_player_bar.dart';
import 'desktop_mushaf_nav_button.dart';
import 'mushaf_floating_overlays.dart';
import 'mushaf_page_widget.dart';
import 'mushaf_spread_views.dart';

class MushafScreenBody extends StatelessWidget {
  final FocusNode focusNode;
  final PageController pageController;
  final PageController spreadPageController;
  final int currentPage;
  final List<int> visiblePages;
  final bool isDark;
  final bool isTvMode;
  final bool isNarrowCoverScreen;
  final bool isTwoPageSpread;
  final bool isAudioActive;
  final bool hasActiveHatim;
  final bool hasTargetSurah;
  final bool hasCompletedActiveHatimInSession;
  final bool hideReadBanner;
  final bool isMarkedAsRead;
  final bool isSurahEnd;
  final SureItem? effectiveSurah;
  final TilavetSecdeItem? activeSecdeItem;
  final bool showSecdePageBanner;
  final bool showDebtBanner;
  final int tilavetDebt;
  final Color goldColor;
  final MushafReadingMode readingMode;
  final int Function(int) rightPageForSpread;
  final int? Function(int) leftPageForSpread;
  final ValueChanged<int> onJumpToPage;
  final ValueChanged<int> onSpreadChanged;
  final ValueChanged<int> onSinglePageChanged;
  final VoidCallback onGoToNextPage;
  final VoidCallback onGoToPreviousPage;
  final VoidCallback onDismissSecdeBanner;
  final VoidCallback onDismissDebtBanner;
  final ValueChanged<SureItem> onMarkSurahRead;
  final VoidCallback onOpenHatimDua;

  const MushafScreenBody({
    super.key,
    required this.focusNode,
    required this.pageController,
    required this.spreadPageController,
    required this.currentPage,
    required this.visiblePages,
    required this.isDark,
    required this.isTvMode,
    required this.isNarrowCoverScreen,
    required this.isTwoPageSpread,
    required this.isAudioActive,
    required this.hasActiveHatim,
    required this.hasTargetSurah,
    required this.hasCompletedActiveHatimInSession,
    required this.hideReadBanner,
    required this.isMarkedAsRead,
    required this.isSurahEnd,
    required this.effectiveSurah,
    required this.activeSecdeItem,
    required this.showSecdePageBanner,
    required this.showDebtBanner,
    required this.tilavetDebt,
    required this.goldColor,
    required this.readingMode,
    required this.rightPageForSpread,
    required this.leftPageForSpread,
    required this.onJumpToPage,
    required this.onSpreadChanged,
    required this.onSinglePageChanged,
    required this.onGoToNextPage,
    required this.onGoToPreviousPage,
    required this.onDismissSecdeBanner,
    required this.onDismissDebtBanner,
    required this.onMarkSurahRead,
    required this.onOpenHatimDua,
  });

  KeyEventResult _handleKeyEvent(BuildContext context, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.space) {
      onGoToNextPage();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.pageUp) {
      onGoToPreviousPage();
      return KeyEventResult.handled;
    }
    final scroll = PrimaryScrollController.maybeOf(context);
    if (scroll == null || !scroll.hasClients) return KeyEventResult.ignored;
    final pos = scroll.position;
    if (key == LogicalKeyboardKey.arrowDown &&
        pos.maxScrollExtent > 2.0 &&
        pos.pixels < pos.maxScrollExtent - 1.0) {
      scroll.animateTo(
        (pos.pixels + 220.0).clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && scroll.offset > 2.0) {
      scroll.animateTo(
        (pos.pixels - 220.0).clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final surah = effectiveSurah;
    return TvRemoteNumberJumpWrapper(
      maxPage: 605,
      onJumpToPage: onJumpToPage,
      child: Focus(
        focusNode: focusNode,
        autofocus: true,
        onKeyEvent: (_, event) => _handleKeyEvent(context, event),
        child: Column(
          children: [
            MushafSecdeTopBanner(
              activeSecdeItem: activeSecdeItem,
              showSecdePageBanner: showSecdePageBanner,
              showDebtBanner: showDebtBanner,
              tilavetDebt: tilavetDebt,
              horizontalPadding: isNarrowCoverScreen ? 10.0 : 16.0,
              onDismissSecdeBanner: onDismissSecdeBanner,
              onDismissDebtBanner: onDismissDebtBanner,
            ),
            Expanded(
              child: Stack(
                children: [
                  if (isTwoPageSpread)
                    MushafSpreadPageView(
                      controller: spreadPageController,
                      currentPage: currentPage,
                      isDark: isDark,
                      goldColor: goldColor,
                      readingMode: readingMode,
                      rightPageForSpread: rightPageForSpread,
                      leftPageForSpread: leftPageForSpread,
                      onSpreadChanged: onSpreadChanged,
                      onOpenHatimDua: onOpenHatimDua,
                    )
                  else
                    MushafSinglePageView(
                      controller: pageController,
                      currentPage: currentPage,
                      goldColor: goldColor,
                      readingMode: readingMode,
                      onPageIndexChanged: onSinglePageChanged,
                    ),
                  if (!isTvMode &&
                      !hasActiveHatim &&
                      surah != null &&
                      isSurahEnd &&
                      (!isMarkedAsRead || !hideReadBanner))
                    MushafSurahReadFloatingButton(
                      surahName: surah.name,
                      isMarkedAsRead: isMarkedAsRead,
                      isAudioActive: isAudioActive,
                      onMarkSurahRead: () => onMarkSurahRead(surah),
                    ),
                  if (visiblePages.any((p) => p >= 604) &&
                      (hasActiveHatim || !hasTargetSurah))
                    MushafEndHatimDuaButton(
                      hasActiveHatim: hasActiveHatim,
                      hasCompletedActiveHatimInSession:
                          hasCompletedActiveHatimInSession,
                      isAudioActive: isAudioActive,
                      onTap: onOpenHatimDua,
                    ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AudioSyncPlayerBar(),
                  ),
                  if ((isDesktopMushafPlatform || isTvMode) && currentPage < 605)
                    MushafDesktopNavButtonOverlay(
                      isNext: true,
                      isAudioActive: isAudioActive,
                      isDark: isDark,
                      onPressed: onGoToNextPage,
                    ),
                  if ((isDesktopMushafPlatform || isTvMode) && currentPage > 1)
                    MushafDesktopNavButtonOverlay(
                      isNext: false,
                      isAudioActive: isAudioActive,
                      isDark: isDark,
                      onPressed: onGoToPreviousPage,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
