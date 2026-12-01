import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'mushaf_page_palette.dart';
import 'mushaf_reading_mode.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Mushaf sayfası dış tezhip çerçevesi, üst bilgi barı ve alt sayfa şeridi.
class MushafPaperFrame extends StatelessWidget {
  final QuranPageData pageData;
  final MushafReadingMode mode;
  final MushafPagePalette palette;
  final bool isDark;
  final bool isTvMode;
  final bool isActivePage;
  final bool? usePrimaryScrollController;
  final List<Widget> pageGroupsWidgets;

  const MushafPaperFrame({
    super.key,
    required this.pageData,
    required this.mode,
    required this.palette,
    required this.isDark,
    required this.isTvMode,
    required this.isActivePage,
    this.usePrimaryScrollController,
    required this.pageGroupsWidgets,
  });

  @override
  Widget build(BuildContext context) {
    final isTvMushafFullFit = isTvMode && mode == MushafReadingMode.mushaf;
    final topInfo = MushafPageHelpers.formatTopSurahVerseInfo(pageData);
    final secdeOnPage = TilavetSecdesiData.getSecdeForPage(pageData.pageNo);

    return LayoutBuilder(
      builder: (context, viewportConstraints) {
        final minSheetHeight = (viewportConstraints.maxHeight -
                (isTvMode ? 10.0 : 24.0))
            .clamp(180.0, double.infinity);
        final minInnerContentHeight =
            (minSheetHeight - (isTvMode ? 54.0 : 68.0))
                .clamp(120.0, double.infinity);

        return SingleChildScrollView(
          primary: usePrimaryScrollController ?? isActivePage,
          physics: const BouncingScrollPhysics(),
          padding: isTvMushafFullFit
              ? const EdgeInsets.fromLTRB(12, 4, 12, 6)
              : const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                constraints: mode == MushafReadingMode.mushaf
                    ? BoxConstraints(minHeight: minSheetHeight)
                    : null,
                decoration: mode == MushafReadingMode.mushaf
                    ? BoxDecoration(
                        color: palette.innerSheetBg,
                        borderRadius:
                            BorderRadius.circular(isTvMode ? 18 : 20),
                        border: Border.all(
                          color: palette.tezhipGold.withValues(alpha: 0.48),
                          width: isTvMode ? 1.6 : 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.25 : 0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      )
                    : null,
                padding: mode == MushafReadingMode.mushaf
                    ? EdgeInsets.fromLTRB(
                        isTvMode ? 22 : 14,
                        isTvMode ? 10 : 12,
                        isTvMode ? 22 : 14,
                        isTvMode ? 12 : 16,
                      )
                    : EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (mode == MushafReadingMode.mushaf)
                      _MushafTopHeaderBar(
                        pageData: pageData,
                        topInfo: topInfo,
                        secdeOnPage: secdeOnPage,
                        isDark: isDark,
                        isTvMode: isTvMode,
                        palette: palette,
                      ),
                    if (mode == MushafReadingMode.mushaf)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: minInnerContentHeight,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: pageGroupsWidgets,
                          ),
                        ),
                      )
                    else
                      ...pageGroupsWidgets,
                  ],
                ),
              ),
              if (!isTvMode) const SizedBox(height: 86),
            ],
          ),
        );
      },
    );
  }
}

class _MushafTopHeaderBar extends StatelessWidget {
  final QuranPageData pageData;
  final String topInfo;
  final TilavetSecdeItem? secdeOnPage;
  final bool isDark;
  final bool isTvMode;
  final MushafPagePalette palette;

  const _MushafTopHeaderBar({
    required this.pageData,
    required this.topInfo,
    required this.secdeOnPage,
    required this.isDark,
    required this.isTvMode,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isTvMode ? 5 : 7,
      ),
      margin: EdgeInsets.only(bottom: isTvMode ? 6 : 10),
      decoration: BoxDecoration(
        color: palette.tezhipGold.withValues(alpha: isDark ? 0.10 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: secdeOnPage != null
              ? const Color(0xFFD97706).withValues(alpha: 0.55)
              : palette.tezhipGold.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              topInfo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Outfit',
                color: palette.headerFooterTextColor,
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (secdeOnPage != null) ...[
            const SizedBox(width: 6),
            ZikirceSecdeInlineBadge(
              isDark: isDark,
              compact: true,
              label: 'Secde (${secdeOnPage!.sureName} ${secdeOnPage!.ayetId})',
              onTap: () => TilavetSecdesiGuideSheet.show(
                context,
                initialSecdeItem: secdeOnPage!,
              ),
            ),
          ],
          const SizedBox(width: 8),
          Text(
            '${pageData.cuzNo}. Cüz • S. ${pageData.pageNo}',
            style: TextStyle(
              fontFamily: 'Outfit',
              color: palette.headerFooterTextColor,
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sayfa altı klasik sayfa numarası şeridi.
class MushafBottomPageStrip extends StatelessWidget {
  final int pageNo;
  final bool isDark;
  final MushafPagePalette palette;

  const MushafBottomPageStrip({
    super.key,
    required this.pageNo,
    required this.isDark,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15191F) : const Color(0xFFF3ECE0),
        border: Border(
          top: BorderSide(
            color: palette.tezhipGold.withValues(alpha: 0.45),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 1,
            width: 36,
            color: palette.tezhipGold.withValues(alpha: 0.45),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Sayfa $pageNo',
              style: TextStyle(
                fontFamily: 'Outfit',
                color: palette.headerFooterTextColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Container(
            height: 1,
            width: 36,
            color: palette.tezhipGold.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}
