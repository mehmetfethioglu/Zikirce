import 'package:flutter/material.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import 'zikirce_ayah_stop_marker.dart';

class SynchronizedAyahWordUnit extends StatelessWidget {
  final String pureWord;
  final List<String> stops;
  final int sureId;
  final int ayetId;
  final int verseIndex;
  final int wordOrder;
  final Widget? leadingNib;
  final bool isLastWord;
  final bool isActiveVerse;
  final int activeWordOrder;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final bool isPlaying;
  final bool isDark;
  final String fontFamily;
  final double fontSize;
  final bool isBoldArabic;
  final bool isArrowTracking;
  final bool maskingMode;
  final GlobalKey? activeWordKey;
  final double maxWidth;
  final Color divineColor;
  final Color waqfColor;
  final Color activeArrowTextColor;
  final List<Shadow> activeArrowShadows;
  final String markerNumber;
  final double markerSize;
  final bool isSecde;
  final void Function(int verseIndex, int wordOrder) onWordTap;
  final VoidCallback onAyahMarkerTap;

  const SynchronizedAyahWordUnit({
    super.key,
    required this.pureWord,
    required this.stops,
    required this.sureId,
    required this.ayetId,
    required this.verseIndex,
    required this.wordOrder,
    this.leadingNib,
    required this.isLastWord,
    required this.isActiveVerse,
    required this.activeWordOrder,
    required this.activeWordDurationMs,
    required this.playbackSpeed,
    required this.isPlaying,
    required this.isDark,
    required this.fontFamily,
    required this.fontSize,
    required this.isBoldArabic,
    required this.isArrowTracking,
    required this.maskingMode,
    required this.activeWordKey,
    required this.maxWidth,
    required this.divineColor,
    required this.waqfColor,
    required this.activeArrowTextColor,
    required this.activeArrowShadows,
    required this.markerNumber,
    required this.markerSize,
    required this.isSecde,
    required this.onWordTap,
    required this.onAyahMarkerTap,
  });

  @override
  Widget build(BuildContext context) {
    final isWordActive = isActiveVerse && activeWordOrder == wordOrder;
    final isMasked =
        maskingMode && isActiveVerse && isPlaying && wordOrder > activeWordOrder;
    final isDivine =
        pureWord.isNotEmpty && QuranWordHighlighter.isDivineWord(pureWord);
    final Color normalTextColor = isDivine
        ? divineColor
        : (isDark ? Colors.white : const Color(0xFF1E2B27));
    final Color activeColor =
        isArrowTracking ? activeArrowTextColor : Colors.white;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          key: isWordActive
              ? activeWordKey
              : ValueKey<String>('w_${verseIndex}_${sureId}_${ayetId}_$wordOrder'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leadingNib != null) ...[
              leadingNib!,
              const SizedBox(width: 4),
            ],
            if (pureWord.isNotEmpty)
              _SynchronizedWordChip(
                pureWord: pureWord,
                sureId: sureId,
                ayetId: ayetId,
                wordOrder: wordOrder,
                isWordActive: isWordActive,
                isMasked: isMasked,
                isArrowTracking: isArrowTracking,
                isDark: isDark,
                isPlaying: isPlaying,
                fontFamily: fontFamily,
                fontSize: fontSize,
                isBoldArabic: isBoldArabic,
                activeColor: activeColor,
                normalTextColor: normalTextColor,
                activeArrowShadows: activeArrowShadows,
                activeWordDurationMs: activeWordDurationMs,
                playbackSpeed: playbackSpeed,
                onTap: () => onWordTap(verseIndex, wordOrder),
              ),
            for (final stop in stops)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: Text(
                  QuranWordHighlighter.mapStopCharacter(stop, fontFamily),
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fontSize * 0.85,
                    fontWeight: FontWeight.normal,
                    color: waqfColor,
                  ),
                ),
              ),
            if (isLastWord) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onAyahMarkerTap,
                child: ZikirceAyahStopMarker(
                  number: markerNumber,
                  size: markerSize,
                  isDark: isDark,
                  isHighlight: isActiveVerse,
                  isSecde: isSecde,
                  fontFamily: fontFamily,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SynchronizedWordChip extends StatelessWidget {
  final String pureWord;
  final int sureId;
  final int ayetId;
  final int wordOrder;
  final bool isWordActive;
  final bool isMasked;
  final bool isArrowTracking;
  final bool isDark;
  final bool isPlaying;
  final String fontFamily;
  final double fontSize;
  final bool isBoldArabic;
  final Color activeColor;
  final Color normalTextColor;
  final List<Shadow> activeArrowShadows;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final VoidCallback onTap;

  const _SynchronizedWordChip({
    required this.pureWord,
    required this.sureId,
    required this.ayetId,
    required this.wordOrder,
    required this.isWordActive,
    required this.isMasked,
    required this.isArrowTracking,
    required this.isDark,
    required this.isPlaying,
    required this.fontFamily,
    required this.fontSize,
    required this.isBoldArabic,
    required this.activeColor,
    required this.normalTextColor,
    required this.activeArrowShadows,
    required this.activeWordDurationMs,
    required this.playbackSpeed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool highlightBg = !isArrowTracking && isWordActive && !isMasked;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 45),
        padding: isArrowTracking
            ? const EdgeInsets.fromLTRB(5, 2, 5, 8)
            : const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: highlightBg
              ? (isDark ? const Color(0xFF059669) : const Color(0xFF10B981))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            if (highlightBg)
              BoxShadow(
                color: const Color(0xFF10B981).withValues(alpha: 0.6),
                blurRadius: 12,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Text(
              pureWord,
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: fontSize,
                fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
                color: isMasked
                    ? Colors.transparent
                    : (isWordActive ? activeColor : normalTextColor),
                shadows: (isWordActive && isArrowTracking && !isMasked)
                    ? activeArrowShadows
                    : null,
                height: 1.6,
                letterSpacing: -0.1,
              ),
            ),
            if (isMasked)
              _MaskedWordOverlay(isDark: isDark, fontSize: fontSize),
            if (isArrowTracking && isWordActive && !isMasked)
              Positioned(
                bottom: -6,
                left: 0,
                right: 0,
                child: QuranWordTrackingPointer(
                  isDark: isDark,
                  height: 7.5,
                  durationMs: activeWordDurationMs,
                  playbackSpeed: playbackSpeed,
                  isPlaying: isPlaying,
                  wordIdentity: '${sureId}_${ayetId}_$wordOrder',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MaskedWordOverlay extends StatelessWidget {
  final bool isDark;
  final double fontSize;

  const _MaskedWordOverlay({required this.isDark, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF283241).withValues(alpha: 0.9)
              : const Color(0xFFE7EFEA).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFF0F766E).withValues(alpha: 0.22),
          ),
        ),
        child: Center(
          child: Text(
            '•••',
            style: TextStyle(
              fontSize: (fontSize * 0.45).clamp(10.0, 16.0),
              letterSpacing: 1.5,
              color: isDark ? Colors.white54 : const Color(0xFF506861),
            ),
          ),
        ),
      ),
    );
  }
}
