import 'dart:async';
import 'package:flutter/material.dart';
import '../../providers/kuran_audio_state.dart';

/// Dinleme modunda sesin çaldığı sayfayla Mushaf PageController'larını senkronize eder.
class MushafAudioPageSyncController {
  bool _isProgrammaticSync = false;

  bool get isProgrammaticSync => _isProgrammaticSync;

  static int spreadIndexForPage(int page) => (page.clamp(1, 605) - 1) ~/ 2;

  static bool isPageVisible({
    required int targetPage,
    required int currentPage,
    required bool isTwoPageSpread,
  }) {
    final safeTarget = targetPage.clamp(1, 605);
    final safeCurrent = currentPage.clamp(1, 605);
    if (isTwoPageSpread) {
      return spreadIndexForPage(safeTarget) == spreadIndexForPage(safeCurrent);
    }
    return safeTarget == safeCurrent;
  }

  void handleAudioStateChange({
    required KuranAudioState? prev,
    required KuranAudioState next,
    required int currentPage,
    required bool isTwoPageSpread,
    required PageController pageController,
    required PageController spreadPageController,
    required ValueChanged<int> onActivePageUpdated,
    required void Function(int surahId, int ayahId) onAudioVerseReached,
  }) {
    if (!next.isBarVisible) return;

    final verseChanged = prev?.currentSurahId != next.currentSurahId ||
        prev?.currentAyahId != next.currentAyahId ||
        prev?.isBarVisible != true;
    if (verseChanged && (next.isPlaying || next.currentWordOrder > 0)) {
      onAudioVerseReached(next.currentSurahId, next.currentAyahId);
    }

    final audioPage = next.currentPageId;
    if (audioPage == null || !next.isAutoFollowEnabled) return;

    final shouldCheckSync = prev?.currentPageId != audioPage ||
        prev?.isAutoFollowEnabled != next.isAutoFollowEnabled ||
        prev?.isBarVisible != true;
    if (!shouldCheckSync) return;

    final clampedTarget = audioPage.clamp(1, 605);
    if (clampedTarget != currentPage) {
      unawaited(
        syncToAudioPage(
          targetPage: clampedTarget,
          currentPage: currentPage,
          isTwoPageSpread: isTwoPageSpread,
          pageController: pageController,
          spreadPageController: spreadPageController,
          onActivePageUpdated: onActivePageUpdated,
        ),
      );
    }
  }

  Future<void> syncToAudioPage({
    required int targetPage,
    required int currentPage,
    required bool isTwoPageSpread,
    required PageController pageController,
    required PageController spreadPageController,
    required ValueChanged<int> onActivePageUpdated,
  }) async {
    final target = targetPage.clamp(1, 605);
    final current = currentPage.clamp(1, 605);
    onActivePageUpdated(target);

    _isProgrammaticSync = true;
    try {
      if (isTwoPageSpread) {
        final targetSpread = spreadIndexForPage(target);
        final currentSpread = spreadIndexForPage(current);
        if (targetSpread != currentSpread && spreadPageController.hasClients) {
          if ((targetSpread - currentSpread).abs() <= 2) {
            await spreadPageController.animateToPage(
              targetSpread,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInOutCubic,
            );
          } else {
            spreadPageController.jumpToPage(targetSpread);
          }
        }
      } else {
        if (target != current && pageController.hasClients) {
          if ((target - current).abs() <= 2) {
            await pageController.animateToPage(
              target - 1,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInOutCubic,
            );
          } else {
            pageController.jumpToPage(target - 1);
          }
        }
      }
    } finally {
      _isProgrammaticSync = false;
    }
  }
}
