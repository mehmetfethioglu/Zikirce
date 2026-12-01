import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../kuran/presentation/widgets/mushaf_page_widget.dart';
import '../../domain/mukabele_playback_models.dart';
import 'mukabele_tv_app_bar_actions.dart';

/// Mukabele ekranının TV ve Mobil/Masaüstü için uyarlanan üst araç çubuğu.
class MukabeleAppBar extends StatelessWidget implements PreferredSizeWidget {
  final MukabelePlaybackSnapshot snapshot;
  final bool isTvMode;
  final bool isDark;
  final bool isMushafView;
  final bool isMealOnlyView;
  final int effectiveTvSyncOffsetMs;
  final Color scaffoldBg;
  final Color titleColor;
  final Color subtitleColor;
  final Color goldAccent;
  final VoidCallback onExit;
  final VoidCallback onPreviousAyah;
  final VoidCallback onNextAyah;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onCycleSpeed;
  final VoidCallback onOpenTvSyncSheet;
  final VoidCallback onCycleTvViewMode;
  final VoidCallback onToggleMealOnlyView;
  final VoidCallback onToggleMushafView;
  final VoidCallback onOpenJuzSelector;

  const MukabeleAppBar({
    super.key,
    required this.snapshot,
    required this.isTvMode,
    required this.isDark,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.effectiveTvSyncOffsetMs,
    required this.scaffoldBg,
    required this.titleColor,
    required this.subtitleColor,
    required this.goldAccent,
    required this.onExit,
    required this.onPreviousAyah,
    required this.onNextAyah,
    required this.onTogglePlayPause,
    required this.onCycleSpeed,
    required this.onOpenTvSyncSheet,
    required this.onCycleTvViewMode,
    required this.onToggleMealOnlyView,
    required this.onToggleMushafView,
    required this.onOpenJuzSelector,
  });

  @override
  Size get preferredSize => Size.fromHeight(isTvMode ? 52 : kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: isTvMode ? 52 : kToolbarHeight,
      titleSpacing: isTvMode ? 4 : NavigationToolbar.kMiddleSpacing,
      backgroundColor: scaffoldBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: titleColor),
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: titleColor),
        tooltip: 'Geri',
        onPressed: onExit,
      ),
      title: isTvMode
          ? _MukabeleTvTitle(
              snapshot: snapshot,
              titleColor: titleColor,
              goldAccent: goldAccent,
            )
          : _MukabeleMobileTitle(
              snapshot: snapshot,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
            ),
      actions: [
        if (isTvMode)
          MukabeleTvAppBarActions(
            snapshot: snapshot,
            isDark: isDark,
            isMushafView: isMushafView,
            isMealOnlyView: isMealOnlyView,
            effectiveTvSyncOffsetMs: effectiveTvSyncOffsetMs,
            titleColor: titleColor,
            goldAccent: goldAccent,
            onPreviousAyah: onPreviousAyah,
            onNextAyah: onNextAyah,
            onTogglePlayPause: onTogglePlayPause,
            onCycleSpeed: onCycleSpeed,
            onOpenTvSyncSheet: onOpenTvSyncSheet,
            onCycleTvViewMode: onCycleTvViewMode,
            onOpenJuzSelector: onOpenJuzSelector,
          )
        else
          _MukabeleMobileActions(
            isDark: isDark,
            isMushafView: isMushafView,
            isMealOnlyView: isMealOnlyView,
            titleColor: titleColor,
            goldAccent: goldAccent,
            onToggleMealOnlyView: onToggleMealOnlyView,
            onToggleMushafView: onToggleMushafView,
            onOpenJuzSelector: onOpenJuzSelector,
          ),
      ],
    );
  }
}

class _MukabeleTvTitle extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final Color titleColor;
  final Color goldAccent;

  const _MukabeleTvTitle({
    required this.snapshot,
    required this.titleColor,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    final verse = snapshot.currentVerse;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '🕌 ${snapshot.surahName} • Cüz ${snapshot.juzNo} • S. ${snapshot.currentPage}/605',
          style: TextStyle(
            color: titleColor,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: goldAccent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: goldAccent.withValues(alpha: 0.45)),
          ),
          child: Text(
            snapshot.isPlayingBesmele
                ? 'Besmele-i Şerîf'
                : (verse != null
                    ? '${verse.ayetId}. Âyet • ${snapshot.activeWordOrder > 0 ? '${snapshot.activeWordOrder}. Kelime' : 'Hazır'}'
                    : 'Sayfa ${snapshot.currentPage}'),
            style: TextStyle(
              color: goldAccent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _MukabeleMobileTitle extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final Color titleColor;
  final Color subtitleColor;

  const _MukabeleMobileTitle({
    required this.snapshot,
    required this.titleColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🕌 ', style: TextStyle(fontSize: 16)),
            Text(
              'Mukabele • ${snapshot.surahName}',
              style: AppTypography.headingSmall(color: titleColor),
            ),
          ],
        ),
        Text(
          'Cüz ${snapshot.juzNo} • Sayfa ${snapshot.currentPage} / 605',
          style: TextStyle(color: subtitleColor, fontSize: 12),
        ),
      ],
    );
  }
}

class _MukabeleMobileActions extends StatelessWidget {
  final bool isDark;
  final bool isMushafView;
  final bool isMealOnlyView;
  final Color titleColor;
  final Color goldAccent;
  final VoidCallback onToggleMealOnlyView;
  final VoidCallback onToggleMushafView;
  final VoidCallback onOpenJuzSelector;

  const _MukabeleMobileActions({
    required this.isDark,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.titleColor,
    required this.goldAccent,
    required this.onToggleMealOnlyView,
    required this.onToggleMushafView,
    required this.onOpenJuzSelector,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(Icons.text_fields_rounded, color: goldAccent),
          tooltip: 'Hat, Boyut & Okuma Ayarları',
          onPressed: () =>
              QuranReadingSettingsModal.show(context, isDark: isDark),
        ),
        IconButton(
          icon: Icon(
            isMealOnlyView ? Icons.auto_stories_rounded : Icons.subject_rounded,
            color: isMealOnlyView ? goldAccent : titleColor,
          ),
          tooltip: isMealOnlyView
              ? 'Arapça + Meal Görünümü'
              : 'Sadece Meal Görünümü',
          onPressed: () {
            HapticService.selectionClick();
            onToggleMealOnlyView();
          },
        ),
        IconButton(
          icon: Icon(
            isMushafView
                ? Icons.format_list_bulleted_rounded
                : Icons.menu_book_rounded,
            color: goldAccent,
          ),
          tooltip: isMushafView
              ? 'Ayet Listesi Görünümü'
              : 'Mushaf Sayfası Görünümü',
          onPressed: () {
            HapticService.selectionClick();
            onToggleMushafView();
          },
        ),
        IconButton(
          icon: Icon(Icons.grid_view_rounded, color: titleColor),
          tooltip: 'Cüz ve Sayfa Seç',
          onPressed: onOpenJuzSelector,
        ),
      ],
    );
  }
}
