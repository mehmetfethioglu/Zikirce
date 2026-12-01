import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../tv/presentation/widgets/tv_cast_action_button.dart';
import '../screens/quran_search_screen.dart';
import '../screens/surah_juz_index_screen.dart';
import 'mushaf_page_widget.dart';
import 'mushaf_reading_mode_bar.dart';

class MushafAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AsyncValue<QuranPageData> pageAsync;
  final String pageSubtitle;
  final Color scaffoldBg;
  final Color titleColor;
  final Color subtitleColor;
  final Color iconColor;
  final Color goldColor;
  final bool isDark;
  final bool isTvMode;
  final bool isNarrowCoverScreen;
  final bool canUseTwoPageSpread;
  final bool preferTwoPageSpread;
  final MushafReadingMode readingMode;
  final double quranFontSize;
  final VoidCallback onExit;
  final VoidCallback onToggleTwoPageSpread;
  final VoidCallback onCycleTvReadingMode;
  final ValueChanged<MushafReadingMode> onSelectReadingMode;
  final VoidCallback onOpenReadingSettings;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback onOpenJumpToPageDialog;

  const MushafAppBar({
    super.key,
    required this.pageAsync,
    required this.pageSubtitle,
    required this.scaffoldBg,
    required this.titleColor,
    required this.subtitleColor,
    required this.iconColor,
    required this.goldColor,
    required this.isDark,
    required this.isTvMode,
    required this.isNarrowCoverScreen,
    required this.canUseTwoPageSpread,
    required this.preferTwoPageSpread,
    required this.readingMode,
    required this.quranFontSize,
    required this.onExit,
    required this.onToggleTwoPageSpread,
    required this.onCycleTvReadingMode,
    required this.onSelectReadingMode,
    required this.onOpenReadingSettings,
    required this.onJumpToPage,
    required this.onOpenJumpToPageDialog,
  });

  @override
  Size get preferredSize => Size.fromHeight(
      (isTvMode ? 46.0 : kToolbarHeight) + (isTvMode ? 0.0 : 44.0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: isTvMode ? 46 : kToolbarHeight,
      backgroundColor: scaffoldBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: iconColor),
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: iconColor),
        tooltip: 'Geri',
        onPressed: onExit,
      ),
      title: _MushafAppBarTitle(
        pageAsync: pageAsync,
        pageSubtitle: pageSubtitle,
        titleColor: titleColor,
        subtitleColor: subtitleColor,
      ),
      actions: [
        if (canUseTwoPageSpread)
          IconButton(
            icon: Icon(
              preferTwoPageSpread
                  ? Icons.chrome_reader_mode_rounded
                  : Icons.auto_stories_rounded,
              color: preferTwoPageSpread ? goldColor : iconColor,
            ),
            tooltip: context.l10n.isTurkish
                ? (preferTwoPageSpread
                    ? 'Tek Sayfa Görünüme Geç'
                    : 'Çift Sayfa Rahle Görünümü')
                : (preferTwoPageSpread
                    ? 'Switch to Single Page'
                    : 'Two-Page Spread'),
            onPressed: () {
              HapticService.selectionClick();
              onToggleTwoPageSpread();
            },
          ),
        if (isTvMode)
          _MushafTvModeActions(
            readingMode: readingMode,
            quranFontSize: quranFontSize,
            goldColor: goldColor,
            titleColor: titleColor,
            onCycleTvReadingMode: onCycleTvReadingMode,
            onOpenReadingSettings: onOpenReadingSettings,
          )
        else
          IconButton(
            icon: Icon(Icons.text_fields_rounded, color: goldColor),
            tooltip: 'Yazı Boyutu & Meâl Ayarları',
            onPressed: onOpenReadingSettings,
          ),
        if (!isTvMode)
          IconButton(
            icon: Icon(Icons.search_rounded, color: iconColor),
            tooltip: 'Âyet Ara',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QuranSearchScreen()),
              );
            },
          ),
        IconButton(
          icon: Icon(Icons.menu_book_rounded, color: goldColor),
          tooltip: 'Fihrist & Cüzler',
          onPressed: () async {
            final selectedPage = await Navigator.of(context).push<int>(
              MaterialPageRoute(builder: (_) => const SurahJuzIndexScreen()),
            );
            if (selectedPage != null &&
                selectedPage >= 1 &&
                selectedPage <= 605) {
              onJumpToPage(selectedPage);
            }
          },
        ),
        if (isTvMode && !TvModeService.isHardwareTv)
          TvCastIconButton(iconColor: iconColor),
        IconButton(
          icon: Icon(Icons.skip_next_rounded, color: iconColor),
          tooltip: 'Sayfaya Git',
          onPressed: onOpenJumpToPageDialog,
        ),
      ],
      bottom: isTvMode
          ? null
          : MushafReadingModeBar(
              isDark: isDark,
              isNarrowCoverScreen: isNarrowCoverScreen,
              readingMode: readingMode,
              goldColor: goldColor,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
              onSelectReadingMode: onSelectReadingMode,
            ),
    );
  }
}

class _MushafAppBarTitle extends StatelessWidget {
  final AsyncValue<QuranPageData> pageAsync;
  final String pageSubtitle;
  final Color titleColor;
  final Color subtitleColor;

  const _MushafAppBarTitle({
    required this.pageAsync,
    required this.pageSubtitle,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return pageAsync.when(
      data: (data) => Column(
        children: [
          Text(
            '${data.mealSureLabel} • Cüz ${data.cuzNo}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headingSmall(color: titleColor),
          ),
          Text(
            pageSubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: subtitleColor, fontSize: 12),
          ),
        ],
      ),
      loading: () => Text('Kur’ân-ı Kerîm', style: TextStyle(color: titleColor)),
      error: (_, __) =>
          Text('Kur’ân-ı Kerîm', style: TextStyle(color: titleColor)),
    );
  }
}

class _MushafTvModeActions extends StatelessWidget {
  final MushafReadingMode readingMode;
  final double quranFontSize;
  final Color goldColor;
  final Color titleColor;
  final VoidCallback onCycleTvReadingMode;
  final VoidCallback onOpenReadingSettings;

  const _MushafTvModeActions({
    required this.readingMode,
    required this.quranFontSize,
    required this.goldColor,
    required this.titleColor,
    required this.onCycleTvReadingMode,
    required this.onOpenReadingSettings,
  });

  @override
  Widget build(BuildContext context) {
    final modeIcon = switch (readingMode) {
      MushafReadingMode.mushaf => Icons.auto_stories_rounded,
      MushafReadingMode.ayatAndMeal => Icons.view_headline_rounded,
      MushafReadingMode.mealOnly => Icons.subject_rounded,
      MushafReadingMode.tafseer => Icons.subject_rounded,
    };
    final modeLabel = switch (readingMode) {
      MushafReadingMode.mushaf => 'Görünüm: Mushaf',
      MushafReadingMode.ayatAndMeal => 'Görünüm: Âyet + Meâl',
      MushafReadingMode.mealOnly || MushafReadingMode.tafseer => 'Görünüm: Meâl',
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: () {
            HapticService.selectionClick();
            onCycleTvReadingMode();
          },
          icon: Icon(modeIcon, size: 18, color: goldColor),
          label: Text(
            modeLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onOpenReadingSettings,
          icon: Icon(Icons.text_fields_rounded, size: 18, color: goldColor),
          label: Text(
            'Hat & Boyut (${quranFontSize.toInt()}pt)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
        ),
      ],
    );
  }
}
