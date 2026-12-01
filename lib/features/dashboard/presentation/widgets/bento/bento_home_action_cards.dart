import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../kuran/providers/kuran_providers.dart';
import '../../../../settings/providers/settings_provider.dart';
import '../../../providers/dashboard_providers.dart';
import 'favorite_zikir_carousel_controls.dart';
import 'favorite_zikir_page_slide.dart';

/// En çok çekilen zikirleri tek seferde 1 zikir kartı olacak şekilde kaydırılabilir sunan ana sayfa modülü.
class FavoriteZikirsCarouselCard extends ConsumerStatefulWidget {
  const FavoriteZikirsCarouselCard({super.key});

  @override
  ConsumerState<FavoriteZikirsCarouselCard> createState() =>
      _FavoriteZikirsCarouselCardState();
}

class _FavoriteZikirsCarouselCardState
    extends ConsumerState<FavoriteZikirsCarouselCard> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToPage(int index, int count) {
    if (index < 0 || index >= count || !_pageController.hasClients) return;
    HapticService.selectionClick();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = ref.watch(dashboardFavoriteZikirsProvider);
    final arabicFontFamily = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);
    final safePage = items.isEmpty ? 0 : _currentPage.clamp(0, items.length - 1);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.borderStroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ZikirSlideOrnamentPainter(
                    color: colors.accent.withValues(
                      alpha: isDark ? 0.08 : 0.045,
                    ),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) => _FavoriteZikirCarouselContent(
                hasBoundedHeight: constraints.hasBoundedHeight,
                items: items,
                safePage: safePage,
                pageController: _pageController,
                arabicFontFamily: arabicFontFamily,
                isBoldArabic: isBoldArabic,
                highlightDivine: highlightDivine,
                onPageChanged: (idx) {
                  HapticService.selectionClick();
                  setState(() => _currentPage = idx);
                },
                onAnimateToPage: (idx) => _animateToPage(idx, items.length),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteZikirCarouselContent extends StatelessWidget {
  final bool hasBoundedHeight;
  final List<FavoriteZikirCardItem> items;
  final int safePage;
  final PageController pageController;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool highlightDivine;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onAnimateToPage;

  const _FavoriteZikirCarouselContent({
    required this.hasBoundedHeight,
    required this.items,
    required this.safePage,
    required this.pageController,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.highlightDivine,
    required this.onPageChanged,
    required this.onAnimateToPage,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return hasBoundedHeight
          ? const Center(child: EmptyZikirCarouselHint())
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: EmptyZikirCarouselHint(),
            );
    }

    final activeItem = items[safePage];
    final pageView = PageView.builder(
      controller: pageController,
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      onPageChanged: onPageChanged,
      itemBuilder: (_, index) => FavoriteZikirPageSlide(
        key: ValueKey('favorite_zikir_page_${items[index].id}'),
        item: items[index],
        arabicFontFamily: arabicFontFamily,
        isBoldArabic: isBoldArabic,
        highlightDivine: highlightDivine,
      ),
    );

    return Column(
      mainAxisSize: hasBoundedHeight ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (hasBoundedHeight) Expanded(child: pageView) else SizedBox(height: 130, child: pageView),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: FavoriteZikirBottomBar(
            item: activeItem,
            count: items.length,
            currentIndex: safePage,
            onPrevious: safePage > 0 ? () => onAnimateToPage(safePage - 1) : null,
            onNext: safePage < items.length - 1
                ? () => onAnimateToPage(safePage + 1)
                : null,
            onSelectIndex: onAnimateToPage,
          ),
        ),
      ],
    );
  }
}
