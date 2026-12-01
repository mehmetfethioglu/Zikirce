import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_page_widget.dart';

class MushafSpreadPageView extends StatelessWidget {
  final PageController controller;
  final int currentPage;
  final bool isDark;
  final Color goldColor;
  final MushafReadingMode readingMode;
  final int Function(int spreadIndex) rightPageForSpread;
  final int? Function(int spreadIndex) leftPageForSpread;
  final ValueChanged<int> onSpreadChanged;
  final VoidCallback onOpenHatimDua;

  const MushafSpreadPageView({
    super.key,
    required this.controller,
    required this.currentPage,
    required this.isDark,
    required this.goldColor,
    required this.readingMode,
    required this.rightPageForSpread,
    required this.leftPageForSpread,
    required this.onSpreadChanged,
    required this.onOpenHatimDua,
  });

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      key: const ValueKey('mushaf_spread_page_view'),
      controller: controller,
      reverse: true,
      itemCount: 303,
      onPageChanged: onSpreadChanged,
      itemBuilder: (context, spreadIndex) {
        final rightPage = rightPageForSpread(spreadIndex);
        final leftPage = leftPageForSpread(spreadIndex);
        final isSpreadActive =
            rightPage == currentPage || leftPage == currentPage;
        return FoldableTwoPane(
          reverseHorizontal: true,
          axis: FoldableSplitAxis.horizontal,
          paneSpacing: 14.0,
          hingeSeparator: MushafBookSpineDivider(
            isDark: isDark,
            accentColor: goldColor,
          ),
          startPane: MushafPageSlot(
            pageNum: rightPage,
            isActivePage: isSpreadActive,
            usePrimaryScrollController: true,
            readingMode: readingMode,
            goldColor: goldColor,
          ),
          endPane: leftPage != null
              ? MushafPageSlot(
                  pageNum: leftPage,
                  isActivePage: isSpreadActive,
                  usePrimaryScrollController: false,
                  readingMode: readingMode,
                  goldColor: goldColor,
                )
              : MushafSpreadEndLeaf(
                  isDark: isDark,
                  goldColor: goldColor,
                  onOpenHatimDua: onOpenHatimDua,
                ),
        );
      },
    );
  }
}

class MushafSinglePageView extends StatelessWidget {
  final PageController controller;
  final int currentPage;
  final Color goldColor;
  final MushafReadingMode readingMode;
  final ValueChanged<int> onPageIndexChanged;

  const MushafSinglePageView({
    super.key,
    required this.controller,
    required this.currentPage,
    required this.goldColor,
    required this.readingMode,
    required this.onPageIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      key: const ValueKey('mushaf_single_page_view'),
      controller: controller,
      reverse: true,
      itemCount: 605,
      onPageChanged: onPageIndexChanged,
      itemBuilder: (context, index) {
        final pageNum = index + 1;
        return MushafPageSlot(
          pageNum: pageNum,
          isActivePage: pageNum == currentPage,
          usePrimaryScrollController: pageNum == currentPage,
          readingMode: readingMode,
          goldColor: goldColor,
        );
      },
    );
  }
}

class MushafPageSlot extends ConsumerWidget {
  final int pageNum;
  final bool isActivePage;
  final bool usePrimaryScrollController;
  final MushafReadingMode readingMode;
  final Color goldColor;

  const MushafPageSlot({
    super.key,
    required this.pageNum,
    required this.isActivePage,
    required this.usePrimaryScrollController,
    required this.readingMode,
    required this.goldColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageDataAsync = ref.watch(quranPageDataProvider(pageNum));
    return pageDataAsync.when(
      data: (data) => MushafPageWidget(
        pageData: data,
        isMealOnlyMode: readingMode == MushafReadingMode.mealOnly,
        readingMode: readingMode,
        isActivePage: isActivePage,
        usePrimaryScrollController: usePrimaryScrollController,
      ),
      loading: () => Center(
        child: CircularProgressIndicator(color: goldColor),
      ),
      error: (err, _) => Center(
        child: Text(
          'Sayfa yüklenemedi: $err',
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}

class MushafBookSpineDivider extends StatelessWidget {
  final bool isDark;
  final Color accentColor;

  const MushafBookSpineDivider({
    super.key,
    required this.isDark,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            accentColor.withValues(alpha: isDark ? 0.22 : 0.18),
            Colors.transparent,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: Center(
        child: Container(
          width: 1.5,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: isDark ? 0.45 : 0.35),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    );
  }
}

class MushafSpreadEndLeaf extends StatelessWidget {
  final bool isDark;
  final Color goldColor;
  final VoidCallback onOpenHatimDua;

  const MushafSpreadEndLeaf({
    super.key,
    required this.isDark,
    required this.goldColor,
    required this.onOpenHatimDua,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6);
    final titleColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final subColor = isDark ? Colors.white70 : const Color(0xFF506861);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: goldColor.withValues(alpha: 0.42),
            width: 1.4,
          ),
        ),
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_stories_rounded, size: 48, color: goldColor),
              const SizedBox(height: 14),
              Text(
                'Sadakallâhu’l-Azîm',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kur’ân-ı Kerîm’in son sayfasına ulaştınız.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: subColor),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: onOpenHatimDua,
                icon: Icon(Icons.auto_awesome_rounded, color: goldColor),
                label: Text(
                  'Hatim Duasını Aç',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: goldColor.withValues(alpha: 0.65)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
