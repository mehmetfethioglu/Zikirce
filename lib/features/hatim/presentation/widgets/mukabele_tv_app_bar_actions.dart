import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../kuran/presentation/widgets/mushaf_page_widget.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../tv/presentation/widgets/tv_cast_action_button.dart';
import '../../domain/mukabele_playback_models.dart';

/// Zikirce TV modu üst araç çubuğu medya ve görünüm aksiyonları.
class MukabeleTvAppBarActions extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final bool isDark;
  final bool isMushafView;
  final bool isMealOnlyView;
  final int effectiveTvSyncOffsetMs;
  final Color titleColor;
  final Color goldAccent;
  final VoidCallback onPreviousAyah;
  final VoidCallback onNextAyah;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onCycleSpeed;
  final VoidCallback onOpenTvSyncSheet;
  final VoidCallback onCycleTvViewMode;
  final VoidCallback onOpenJuzSelector;

  const MukabeleTvAppBarActions({
    super.key,
    required this.snapshot,
    required this.isDark,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.effectiveTvSyncOffsetMs,
    required this.titleColor,
    required this.goldAccent,
    required this.onPreviousAyah,
    required this.onNextAyah,
    required this.onTogglePlayPause,
    required this.onCycleSpeed,
    required this.onOpenTvSyncSheet,
    required this.onCycleTvViewMode,
    required this.onOpenJuzSelector,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TvTransportControls(
          snapshot: snapshot,
          titleColor: titleColor,
          goldAccent: goldAccent,
          onPreviousAyah: onPreviousAyah,
          onNextAyah: onNextAyah,
          onTogglePlayPause: onTogglePlayPause,
          onCycleSpeed: onCycleSpeed,
        ),
        _TvModeAndCastControls(
          isDark: isDark,
          isMushafView: isMushafView,
          isMealOnlyView: isMealOnlyView,
          effectiveTvSyncOffsetMs: effectiveTvSyncOffsetMs,
          titleColor: titleColor,
          goldAccent: goldAccent,
          onOpenTvSyncSheet: onOpenTvSyncSheet,
          onCycleTvViewMode: onCycleTvViewMode,
          onOpenJuzSelector: onOpenJuzSelector,
        ),
      ],
    );
  }
}

class _TvTransportControls extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final Color titleColor;
  final Color goldAccent;
  final VoidCallback onPreviousAyah;
  final VoidCallback onNextAyah;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onCycleSpeed;

  const _TvTransportControls({
    required this.snapshot,
    required this.titleColor,
    required this.goldAccent,
    required this.onPreviousAyah,
    required this.onNextAyah,
    required this.onTogglePlayPause,
    required this.onCycleSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final disabledColor = titleColor.withValues(alpha: 0.3);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(
            Icons.skip_previous_rounded,
            color: snapshot.isPlayingBesmele ? disabledColor : titleColor,
            size: 22,
          ),
          tooltip: 'Önceki Âyet (▲)',
          onPressed: snapshot.isPlayingBesmele ? null : onPreviousAyah,
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
            backgroundColor: goldAccent.withValues(alpha: 0.15),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: BorderSide(color: goldAccent.withValues(alpha: 0.55)),
            ),
          ),
          onPressed: onTogglePlayPause,
          icon: snapshot.isBuffering
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(color: goldAccent, strokeWidth: 2.2),
                )
              : Icon(
                  snapshot.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                  color: goldAccent,
                  size: 22,
                ),
          label: Text(
            snapshot.isPlaying ? 'Duraklat' : 'Oynat',
            style: TextStyle(color: titleColor, fontWeight: FontWeight.w900, fontSize: 12.5),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(
            Icons.skip_next_rounded,
            color: snapshot.isPlayingBesmele ? disabledColor : titleColor,
            size: 22,
          ),
          tooltip: 'Sonraki Âyet (▼)',
          onPressed: snapshot.isPlayingBesmele ? null : onNextAyah,
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 34),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: onCycleSpeed,
          child: Text(
            '${snapshot.playbackSpeed}x',
            style: TextStyle(color: goldAccent, fontWeight: FontWeight.w900, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

class _TvModeAndCastControls extends ConsumerWidget {
  final bool isDark;
  final bool isMushafView;
  final bool isMealOnlyView;
  final int effectiveTvSyncOffsetMs;
  final Color titleColor;
  final Color goldAccent;
  final VoidCallback onOpenTvSyncSheet;
  final VoidCallback onCycleTvViewMode;
  final VoidCallback onOpenJuzSelector;

  const _TvModeAndCastControls({
    required this.isDark,
    required this.isMushafView,
    required this.isMealOnlyView,
    required this.effectiveTvSyncOffsetMs,
    required this.titleColor,
    required this.goldAccent,
    required this.onOpenTvSyncSheet,
    required this.onCycleTvViewMode,
    required this.onOpenJuzSelector,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fontPt = ref.watch(quranFontSizeProvider).toInt();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          key: const Key('tv_mukabele_sync_btn'),
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 34),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          onPressed: onOpenTvSyncSheet,
          icon: Icon(Icons.av_timer_rounded, color: goldAccent, size: 17),
          label: Text(
            '${effectiveTvSyncOffsetMs}ms',
            style: TextStyle(color: titleColor, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
          onPressed: () {
            HapticService.selectionClick();
            onCycleTvViewMode();
          },
          icon: Icon(
            isMushafView
                ? Icons.menu_book_rounded
                : (isMealOnlyView ? Icons.subject_rounded : Icons.format_list_bulleted_rounded),
            color: goldAccent,
            size: 18,
          ),
          label: Text(
            isMushafView ? 'Mushaf' : (isMealOnlyView ? 'Meâl' : 'Liste'),
            style: TextStyle(color: titleColor, fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
          onPressed: () => QuranReadingSettingsModal.show(context, isDark: isDark),
          icon: Icon(Icons.text_fields_rounded, color: goldAccent, size: 18),
          label: Text(
            '${fontPt}pt',
            style: TextStyle(color: titleColor, fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
        ),
        if (!TvModeService.isHardwareTv) TvCastIconButton(iconColor: titleColor),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(Icons.grid_view_rounded, color: titleColor, size: 20),
          tooltip: 'Cüz ve Sayfa Seç',
          onPressed: onOpenJuzSelector,
        ),
      ],
    );
  }
}
