import 'package:flutter/material.dart';

import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../domain/mukabele_playback_models.dart';

/// Mobil ve katlanabilir cihazlar için alt yüzen Mukabele oynatma çubuğu.
class MukabeleBottomBar extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final bool isMushafView;
  final Color backgroundColor;
  final Color titleColor;
  final Color goldColor;
  final bool isDark;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onPreviousAyah;
  final VoidCallback onNextAyah;
  final VoidCallback onCyclePlaybackSpeed;

  const MukabeleBottomBar({
    super.key,
    required this.snapshot,
    required this.isMushafView,
    required this.backgroundColor,
    required this.titleColor,
    required this.goldColor,
    required this.isDark,
    required this.onTogglePlayPause,
    required this.onPreviousAyah,
    required this.onNextAyah,
    required this.onCyclePlaybackSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final disabledColor = titleColor.withValues(alpha: 0.3);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: goldColor.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: snapshot.isBuffering
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: goldColor,
                      strokeWidth: 2.5,
                    ),
                  )
                : Icon(
                    snapshot.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded,
                    color: goldColor,
                    size: 38,
                  ),
            onPressed: onTogglePlayPause,
          ),
          IconButton(
            icon: Icon(
              Icons.skip_previous_rounded,
              color: snapshot.isPlayingBesmele ? disabledColor : titleColor,
              size: 24,
            ),
            tooltip: 'Önceki Âyet',
            onPressed: snapshot.isPlayingBesmele ? null : onPreviousAyah,
          ),
          IconButton(
            icon: Icon(
              Icons.skip_next_rounded,
              color: snapshot.isPlayingBesmele ? disabledColor : titleColor,
              size: 24,
            ),
            tooltip: 'Sonraki Âyet',
            onPressed: snapshot.isPlayingBesmele ? null : onNextAyah,
          ),
          Expanded(
            child: _BottomBarTrackInfo(
              snapshot: snapshot,
              isMushafView: isMushafView,
              titleColor: titleColor,
              goldColor: goldColor,
            ),
          ),
          InkWell(
            onTap: onCyclePlaybackSpeed,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white12
                    : Colors.black.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${snapshot.playbackSpeed}x',
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomBarTrackInfo extends StatelessWidget {
  final MukabelePlaybackSnapshot snapshot;
  final bool isMushafView;
  final Color titleColor;
  final Color goldColor;

  const _BottomBarTrackInfo({
    required this.snapshot,
    required this.isMushafView,
    required this.titleColor,
    required this.goldColor,
  });

  @override
  Widget build(BuildContext context) {
    final activeVerse = snapshot.currentVerse;
    final surahLabel = activeVerse != null
        ? (activeVerse.sure?.sureNameTurkish ?? '${activeVerse.sureId}. Sûre')
        : '';
    final totalWords = activeVerse != null
        ? QuranAyahWordParser.parse(activeVerse.ayetText).length
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          snapshot.isPlayingBesmele
              ? 'Besmele-i Şerif'
              : (activeVerse != null
                  ? '$surahLabel • ${activeVerse.ayetId}. Âyet'
                  : 'Sayfa ${snapshot.currentPage}'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        Text(
          snapshot.isPlayingBesmele
              ? 'Dinleme Başlangıcı'
              : (snapshot.activeWordOrder > 0 && totalWords > 0
                  ? 'Kelime ${snapshot.activeWordOrder} / $totalWords • ${isMushafView ? 'Mushaf' : 'Liste'}'
                  : (isMushafView ? 'Mushaf Modu' : 'Liste Modu')),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: goldColor,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
