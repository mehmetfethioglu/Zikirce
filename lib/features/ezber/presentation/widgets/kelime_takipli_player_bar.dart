import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../domain/kelime_takipli_models.dart';

/// Floating glassmorphism player bar for word-synchronized playback control.
class KelimeTakipliPlayerBar extends StatelessWidget {
  final TalimTargetType targetType;
  final List<QuranAyatModel> verses;
  final int currentVerseIndex;
  final bool hasMarkedSurahAsCompleted;
  final bool isPlayingBesmele;
  final int activeWordOrder;
  final double playbackSpeed;
  final int repeatMode;
  final bool isPlaying;
  final bool isAudioBuffering;
  final bool isScopeLoopEnabled;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color borderStroke;
  final bool isDark;
  final VoidCallback onMarkSurahCompleted;
  final VoidCallback onCyclePlaybackSpeed;
  final VoidCallback onCycleRepeatMode;
  final VoidCallback? onPreviousVerse;
  final VoidCallback onTogglePlayPause;
  final VoidCallback? onNextVerse;
  final VoidCallback onToggleScopeLoop;

  const KelimeTakipliPlayerBar({
    super.key,
    required this.targetType,
    required this.verses,
    required this.currentVerseIndex,
    required this.hasMarkedSurahAsCompleted,
    required this.isPlayingBesmele,
    required this.activeWordOrder,
    required this.playbackSpeed,
    required this.repeatMode,
    required this.isPlaying,
    required this.isAudioBuffering,
    required this.isScopeLoopEnabled,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.borderStroke,
    required this.isDark,
    required this.onMarkSurahCompleted,
    required this.onCyclePlaybackSpeed,
    required this.onCycleRepeatMode,
    required this.onPreviousVerse,
    required this.onTogglePlayPause,
    required this.onNextVerse,
    required this.onToggleScopeLoop,
  });

  @override
  Widget build(BuildContext context) {
    const accentTeal = Color(0xFF0D9488);
    final currentVerse =
        verses.isNotEmpty && currentVerseIndex < verses.length ? verses[currentVerseIndex] : null;
    final totalWords =
        currentVerse != null ? QuranAyahWordParser.parse(currentVerse.ayetText).length : 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: borderStroke),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08), blurRadius: 20, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (targetType == TalimTargetType.surah &&
                verses.isNotEmpty &&
                currentVerseIndex == verses.length - 1)
              _SurahCompletedCtaButton(
                hasMarkedSurahAsCompleted: hasMarkedSurahAsCompleted,
                onPressed: onMarkSurahCompleted,
              ),
            if (currentVerse != null)
              _PlayerTopStatusRow(
                currentVerse: currentVerse,
                isPlayingBesmele: isPlayingBesmele,
                activeWordOrder: activeWordOrder,
                totalWords: totalWords,
                playbackSpeed: playbackSpeed,
                primaryTextColor: primaryTextColor,
                borderStroke: borderStroke,
                onCyclePlaybackSpeed: onCyclePlaybackSpeed,
              ),
            const SizedBox(height: 10),
            _PlayerTransportControls(
              repeatMode: repeatMode,
              isPlayingBesmele: isPlayingBesmele,
              isPlaying: isPlaying,
              isAudioBuffering: isAudioBuffering,
              isScopeLoopEnabled: isScopeLoopEnabled,
              accentTeal: accentTeal,
              primaryTextColor: primaryTextColor,
              secondaryTextColor: secondaryTextColor,
              onCycleRepeatMode: onCycleRepeatMode,
              onPreviousVerse: onPreviousVerse,
              onTogglePlayPause: onTogglePlayPause,
              onNextVerse: onNextVerse,
              onToggleScopeLoop: onToggleScopeLoop,
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahCompletedCtaButton extends StatelessWidget {
  final bool hasMarkedSurahAsCompleted;
  final VoidCallback onPressed;

  const _SurahCompletedCtaButton({
    required this.hasMarkedSurahAsCompleted,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: hasMarkedSurahAsCompleted ? const Color(0xFF0F766E) : const Color(0xFF0D9488),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 9),
        ),
        onPressed: hasMarkedSurahAsCompleted ? null : onPressed,
        icon: Icon(
          hasMarkedSurahAsCompleted ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
          color: Colors.white,
          size: 18,
        ),
        label: Text(
          hasMarkedSurahAsCompleted ? 'Sûre Okundu / Dinlendi' : 'Sûreyi Dinledim & Tamamladım',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
        ),
      ),
    );
  }
}

class _PlayerTopStatusRow extends StatelessWidget {
  final QuranAyatModel currentVerse;
  final bool isPlayingBesmele;
  final int activeWordOrder;
  final int totalWords;
  final double playbackSpeed;
  final Color primaryTextColor;
  final Color borderStroke;
  final VoidCallback onCyclePlaybackSpeed;

  const _PlayerTopStatusRow({
    required this.currentVerse,
    required this.isPlayingBesmele,
    required this.activeWordOrder,
    required this.totalWords,
    required this.playbackSpeed,
    required this.primaryTextColor,
    required this.borderStroke,
    required this.onCyclePlaybackSpeed,
  });

  @override
  Widget build(BuildContext context) {
    const accentTeal = Color(0xFF0D9488);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          isPlayingBesmele
              ? 'Besmele-i Şerif'
              : '${currentVerse.sure?.sureNameTurkish ?? ''} · ${currentVerse.ayetId}. Âyet',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: primaryTextColor),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isPlayingBesmele && activeWordOrder > 0 && totalWords > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: accentTeal.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: Text(
                  'Kelime: $activeWordOrder / $totalWords',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accentTeal),
                ),
              ),
              const SizedBox(width: 8),
            ],
            InkWell(
              onTap: onCyclePlaybackSpeed,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: borderStroke.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(8)),
                child: Text('${playbackSpeed}x', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primaryTextColor)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlayerTransportControls extends StatelessWidget {
  final int repeatMode;
  final bool isPlayingBesmele;
  final bool isPlaying;
  final bool isAudioBuffering;
  final bool isScopeLoopEnabled;
  final Color accentTeal;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onCycleRepeatMode;
  final VoidCallback? onPreviousVerse;
  final VoidCallback onTogglePlayPause;
  final VoidCallback? onNextVerse;
  final VoidCallback onToggleScopeLoop;

  const _PlayerTransportControls({
    required this.repeatMode,
    required this.isPlayingBesmele,
    required this.isPlaying,
    required this.isAudioBuffering,
    required this.isScopeLoopEnabled,
    required this.accentTeal,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onCycleRepeatMode,
    required this.onPreviousVerse,
    required this.onTogglePlayPause,
    required this.onNextVerse,
    required this.onToggleScopeLoop,
  });

  @override
  Widget build(BuildContext context) {
    final repeatLabel = repeatMode == 1 ? '1x' : (repeatMode == 0 ? '∞' : '${repeatMode}x');

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.repeat_rounded, color: repeatMode != 1 ? accentTeal : secondaryTextColor, size: 20),
              Text(repeatLabel, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: repeatMode != 1 ? accentTeal : secondaryTextColor)),
            ],
          ),
          tooltip: 'Âyet Tekrar Sayısı',
          onPressed: onCycleRepeatMode,
        ),
        IconButton(
          icon: Icon(Icons.skip_previous_rounded, color: isPlayingBesmele ? primaryTextColor.withValues(alpha: 0.3) : primaryTextColor, size: 28),
          tooltip: 'Önceki Âyet',
          onPressed: isPlayingBesmele ? null : onPreviousVerse,
        ),
        GestureDetector(
          onTap: onTogglePlayPause,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [accentTeal, const Color(0xFF0F766E)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: accentTeal.withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: Center(
              child: isAudioBuffering
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 32),
            ),
          ),
        ),
        IconButton(
          icon: Icon(Icons.skip_next_rounded, color: isPlayingBesmele ? primaryTextColor.withValues(alpha: 0.3) : primaryTextColor, size: 28),
          tooltip: 'Sonraki Âyet',
          onPressed: isPlayingBesmele ? null : onNextVerse,
        ),
        IconButton(
          icon: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sync_rounded, color: isScopeLoopEnabled ? accentTeal : secondaryTextColor, size: 20),
              Text(isScopeLoopEnabled ? 'Döngü' : 'Bölüm', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isScopeLoopEnabled ? accentTeal : secondaryTextColor)),
            ],
          ),
          tooltip: isScopeLoopEnabled ? 'Bölüm Döngüsü: Açık (Bölüm bitince baştan başlar)' : 'Bölüm Döngüsü: Kapalı (Bölüm bitince durur)',
          onPressed: onToggleScopeLoop,
        ),
      ],
    );
  }
}
