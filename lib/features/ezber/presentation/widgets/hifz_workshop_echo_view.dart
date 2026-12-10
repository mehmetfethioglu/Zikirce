import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Stage 2: Echo shadowing mode (Reciter plays -> silent student repeat window).
class HifzWorkshopEchoStageView extends StatelessWidget {
  final QuranAyatModel verse;
  final String mealText;
  final int versePosition;
  final int totalVerses;
  final int repeatTarget;
  final int currentRepeat;
  final double playbackSpeed;
  final bool isEchoEnabled;
  final bool isEchoRunning;
  final bool isWaitingEcho;
  final double echoProgress;
  final String arabicFont;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final ValueChanged<int> onRepeatChanged;
  final VoidCallback onToggleSpeed;
  final ValueChanged<bool> onToggleEchoPause;
  final VoidCallback onTogglePlay;
  final VoidCallback? onPreviousVerse;
  final VoidCallback? onNextVerse;

  const HifzWorkshopEchoStageView({
    super.key,
    required this.verse,
    required this.mealText,
    required this.versePosition,
    required this.totalVerses,
    required this.repeatTarget,
    required this.currentRepeat,
    required this.playbackSpeed,
    required this.isEchoEnabled,
    required this.isEchoRunning,
    required this.isWaitingEcho,
    required this.echoProgress,
    required this.arabicFont,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onRepeatChanged,
    required this.onToggleSpeed,
    required this.onToggleEchoPause,
    required this.onTogglePlay,
    required this.onPreviousVerse,
    required this.onNextVerse,
  });

  @override
  Widget build(BuildContext context) {
    final echoColor = isWaitingEcho ? const Color(0xFFF59E0B) : accent;
    final statusLabel = !isEchoRunning
        ? 'Başlatmak için oynat tuşuna dokunun'
        : isWaitingEcho
            ? '🗣️ Sıra Sende — Sesli Tekrar Et ($currentRepeat/$repeatTarget)'
            : '🎧 Kurrâ Okuyor — Dikkatle Dinle ($currentRepeat/$repeatTarget)';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: echoColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: echoColor.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                statusLabel,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: echoColor),
              ),
              if (isWaitingEcho) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: echoProgress.clamp(0.0, 1.0),
                    minHeight: 6,
                    color: echoColor,
                    backgroundColor: echoColor.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderStroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ayet $versePosition / $totalVerses (${verse.ayetId}. Ayet)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: accent),
              ),
              const SizedBox(height: 10),
              QuranStyleArabicText(
                text: verse.ayetText,
                textAlign: TextAlign.center,
                fontFamilyOverride: arabicFont,
                fontSize: 25,
                boldOverride: true,
                color: primaryText,
                height: 1.9,
              ),
              if (mealText.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  mealText,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.4, color: secondaryText),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final count in [2, 3, 5])
              ChoiceChip(
                label: Text('${count}x Tekrar'),
                selected: repeatTarget == count,
                selectedColor: accent.withValues(alpha: 0.2),
                onSelected: (_) => onRepeatChanged(count),
              ),
            ActionChip(label: Text('${playbackSpeed}x Hız'), onPressed: onToggleSpeed),
            FilterChip(
              label: const Text('Sessiz Bekleme'),
              selected: isEchoEnabled,
              selectedColor: accent.withValues(alpha: 0.2),
              onSelected: onToggleEchoPause,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              onPressed: onPreviousVerse,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: onTogglePlay,
              style: ElevatedButton.styleFrom(
                backgroundColor: isEchoRunning ? const Color(0xFFEF4444) : accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: Icon(isEchoRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Text(
                isEchoRunning ? 'Durdur' : 'Echo Başlat',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 16),
            IconButton.filledTonal(
              onPressed: onNextVerse,
              icon: const Icon(Icons.skip_next_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
