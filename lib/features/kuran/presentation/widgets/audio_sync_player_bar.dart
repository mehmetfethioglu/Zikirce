import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../providers/kuran_providers.dart';

class AudioSyncPlayerBar extends ConsumerWidget {
  const AudioSyncPlayerBar({super.key});

  String _resolveSurahName(int surahId) {
    final found = SurahDataProvider.surahs
        .where((s) => s.id == surahId)
        .firstOrNull;
    return found?.name ?? '$surahId. Sûre';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(kuranAudioNotifierProvider);
    if (!audioState.isBarVisible) {
      return const SizedBox.shrink();
    }

    final audioNotifier = ref.read(kuranAudioNotifierProvider.notifier);
    final viewedPage = ref.watch(currentMushafPageProvider);
    final playingPage = audioState.currentPageId;
    final isDetachedFromPlayingPage = playingPage != null &&
        (!audioState.isAutoFollowEnabled || playingPage != viewedPage);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark
        ? const Color(0xFF121418).withValues(alpha: 0.96)
        : const Color(0xFFFFFDF8).withValues(alpha: 0.97);
    final titleColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final borderColor = isDark
        ? AppColors.gold500.withValues(alpha: 0.4)
        : const Color(0xFFC5A358);
    final trackColor =
        isDark ? const Color(0xFF1C222A) : const Color(0xFFE5DFC9);
    final progressColor =
        isDark ? AppColors.gold500 : const Color(0xFF165241);
    final accentColor = isDark ? AppColors.gold400 : AppColors.emerald700;
    final surahName = _resolveSurahName(audioState.currentSurahId);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: barBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _PlayerTransportButton(
            key: const Key('audio_sync_prev_button'),
            icon: Icons.skip_previous_rounded,
            tooltip: 'Önceki Âyet',
            color: accentColor,
            onPressed: () {
              HapticService.selectionClick();
              unawaited(audioNotifier.skipToPreviousVerse());
            },
          ),
          _PlayPauseButton(
            isLoading: audioState.isLoading,
            isPlaying: audioState.isPlaying,
            accentColor: accentColor,
            onPressed: () => audioNotifier.togglePlayPause(),
          ),
          _PlayerTransportButton(
            key: const Key('audio_sync_next_button'),
            icon: Icons.skip_next_rounded,
            tooltip: 'Sonraki Âyet',
            color: accentColor,
            onPressed: () {
              HapticService.selectionClick();
              unawaited(audioNotifier.skipToNextVerse());
            },
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$surahName • ${audioState.currentAyahId}. Âyet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: audioState.playbackProgress,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    minHeight: 4,
                  ),
                ),
                if (playingPage != null) ...[
                  const SizedBox(height: 5),
                  _PageFollowBadge(
                    playingPage: playingPage,
                    isDetached: isDetachedFromPlayingPage,
                    isDark: isDark,
                    onReturnToPlayingPage: () {
                      HapticService.tapClick();
                      audioNotifier.setAutoFollowEnabled(true);
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            key: const Key('audio_sync_stop_button'),
            style: IconButton.styleFrom(
              minimumSize: const Size(32, 36),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            tooltip: 'Dinlemeyi Durdur',
            icon: Icon(
              Icons.close_rounded,
              color: isDark ? Colors.white54 : const Color(0xFF6B7280),
              size: 20,
            ),
            onPressed: () => audioNotifier.stop(),
          ),
        ],
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  final bool isLoading;
  final bool isPlaying;
  final Color accentColor;
  final VoidCallback onPressed;

  const _PlayPauseButton({
    required this.isLoading,
    required this.isPlaying,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('audio_sync_play_pause_button'),
      style: IconButton.styleFrom(
        minimumSize: const Size(36, 38),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: isLoading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: accentColor,
                strokeWidth: 2.5,
              ),
            )
          : Icon(
              isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: accentColor,
              size: 32,
            ),
      onPressed: onPressed,
    );
  }
}

class _PlayerTransportButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  const _PlayerTransportButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      style: IconButton.styleFrom(
        minimumSize: const Size(28, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      tooltip: tooltip,
      icon: Icon(icon, color: color, size: 22),
      onPressed: onPressed,
    );
  }
}

class _PageFollowBadge extends StatelessWidget {
  final int playingPage;
  final bool isDetached;
  final bool isDark;
  final VoidCallback onReturnToPlayingPage;

  const _PageFollowBadge({
    required this.playingPage,
    required this.isDetached,
    required this.isDark,
    required this.onReturnToPlayingPage,
  });

  @override
  Widget build(BuildContext context) {
    if (isDetached) {
      return Material(
        color: const Color(0xFFD97706),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: const Key('audio_sync_return_to_playing_page'),
          onTap: onReturnToPlayingPage,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 11,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Sayfa $playingPage\'e Dön',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bg = isDark
        ? AppColors.emerald500.withValues(alpha: 0.18)
        : AppColors.emerald700.withValues(alpha: 0.1);
    final fg = isDark ? const Color(0xFF34D399) : AppColors.emerald700;

    return Container(
      key: const Key('audio_sync_following_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Takipte • Sayfa $playingPage',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
