import 'package:flutter/material.dart';

/// Tekil sayfa ve iki sayfa (spread) Mushaf `PageController` yönetimini izole eder.
class MushafPageNavigationController {
  late PageController pageController;
  late PageController spreadPageController;
  bool isCurrentlyTwoPageSpread = false;
  bool _hasInitializedLayoutMode = false;

  MushafPageNavigationController({required int initialPage}) {
    final safePage = initialPage.clamp(1, 605);
    pageController = PageController(initialPage: safePage - 1);
    spreadPageController = PageController(
      initialPage: spreadIndexForPage(safePage),
    );
  }

  static int spreadIndexForPage(int page) => (page.clamp(1, 605) - 1) ~/ 2;

  static int rightPageForSpread(int spreadIndex) =>
      spreadIndex.clamp(0, 302) * 2 + 1;

  static int? leftPageForSpread(int spreadIndex) {
    final left = rightPageForSpread(spreadIndex) + 1;
    return left <= 605 ? left : null;
  }

  List<int> visiblePagesForPage(int page) {
    if (!isCurrentlyTwoPageSpread) return <int>[page];
    final spread = spreadIndexForPage(page);
    final right = rightPageForSpread(spread);
    final left = leftPageForSpread(spread);
    return <int>[right, if (left != null) left];
  }

  void syncLayoutMode({
    required bool isTwoPageSpread,
    required int currentPage,
    required int Function() readCurrentPage,
    required bool Function() isMounted,
  }) {
    if (!_hasInitializedLayoutMode) {
      _hasInitializedLayoutMode = true;
      isCurrentlyTwoPageSpread = isTwoPageSpread;
      return;
    }
    if (isCurrentlyTwoPageSpread == isTwoPageSpread) return;
    isCurrentlyTwoPageSpread = isTwoPageSpread;
    final pageNow = currentPage.clamp(1, 605);

    if (isTwoPageSpread && !spreadPageController.hasClients) {
      spreadPageController.dispose();
      spreadPageController = PageController(
        initialPage: spreadIndexForPage(pageNow),
      );
      return;
    }
    if (!isTwoPageSpread && !pageController.hasClients) {
      pageController.dispose();
      pageController = PageController(initialPage: pageNow - 1);
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isMounted()) return;
      final activePage = readCurrentPage().clamp(1, 605);
      if (isTwoPageSpread && spreadPageController.hasClients) {
        spreadPageController.jumpToPage(spreadIndexForPage(activePage));
      } else if (!isTwoPageSpread && pageController.hasClients) {
        pageController.jumpToPage(activePage - 1);
      }
    });
  }

  int jumpToPage(int targetPage) {
    final target = targetPage.clamp(1, 605);
    if (pageController.hasClients) {
      pageController.jumpToPage(target - 1);
    }
    if (spreadPageController.hasClients) {
      spreadPageController.jumpToPage(spreadIndexForPage(target));
    }
    return target;
  }

  int? turnPage({required int delta, required int currentPage}) {
    if (isCurrentlyTwoPageSpread) {
      final targetSpread = spreadIndexForPage(currentPage) + delta;
      if (targetSpread < 0 || targetSpread > 302) return null;
      final targetPage = rightPageForSpread(targetSpread);
      if (spreadPageController.hasClients) {
        spreadPageController.animateToPage(
          targetSpread,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
        );
      }
      return targetPage;
    }
    final next = currentPage + delta;
    if (next < 1 || next > 605) return null;
    if (pageController.hasClients) {
      pageController.animateToPage(
        next - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      );
    }
    return next;
  }

  void dispose() {
    pageController.dispose();
    spreadPageController.dispose();
  }
}
