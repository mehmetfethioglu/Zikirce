import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/hifz_workshop_engine.dart';

/// Stage 1: Verse-by-verse meaning overview and reciter listen-along.
class HifzWorkshopMealStageView extends StatelessWidget {
  final List<QuranAyatModel> verses;
  final Map<String, String> mealMap;
  final String arabicFont;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final ValueChanged<QuranAyatModel> onPlayVerse;
  final VoidCallback onProceedToEcho;

  const HifzWorkshopMealStageView({
    super.key,
    required this.verses,
    required this.mealMap,
    required this.arabicFont,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onPlayVerse,
    required this.onProceedToEcho,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: verses.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        if (idx == verses.length) {
          return ElevatedButton.icon(
            onPressed: onProceedToEcho,
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.headphones_rounded, size: 18),
            label: const Text('Aşinalık Tamam · Echo Moduna Geç', style: TextStyle(fontWeight: FontWeight.bold)),
          );
        }
        final v = verses[idx];
        final meal = mealMap['${v.sureId}_${v.ayetId}'] ?? '';
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderStroke),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${v.ayetId}. Ayet',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.volume_up_rounded, color: accent, size: 20),
                    tooltip: 'Ayet Dinle',
                    onPressed: () => onPlayVerse(v),
                  ),
                ],
              ),
              QuranStyleArabicText(
                text: v.ayetText,
                textAlign: TextAlign.right,
                fontFamilyOverride: arabicFont,
                fontSize: 22,
                boldOverride: true,
                color: primaryText,
                height: 1.75,
              ),
              if (meal.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(meal, style: TextStyle(fontSize: 12.5, height: 1.45, color: secondaryText)),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Stage 3: Classical cumulative verse chaining (rabt) + page-end ulama.
class HifzWorkshopChainStageView extends StatelessWidget {
  final CumulativeChainStep step;
  final List<QuranAyatModel> allVersesWithUlama;
  final bool isPlayingChain;
  final String arabicFont;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final VoidCallback onPlayChain;
  final VoidCallback? onPreviousStep;
  final VoidCallback onNextStep;

  const HifzWorkshopChainStageView({
    super.key,
    required this.step,
    required this.allVersesWithUlama,
    required this.isPlayingChain,
    required this.arabicFont,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onPlayChain,
    required this.onPreviousStep,
    required this.onNextStep,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = step.isPageEndUlama ? const Color(0xFFD97706) : accent;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
          ),
          child: Text(
            '🔗 Adım ${step.stepNumber}/${step.totalSteps} · ${step.label}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: badgeColor),
          ),
        ),
        const SizedBox(height: 12),
        for (final idx in step.verseIndices)
          if (idx >= 0 && idx < allVersesWithUlama.length)
            _ChainVerseTile(
              verse: allVersesWithUlama[idx],
              isFocus: idx == step.focusVerseIndex,
              isUlamaNextPage: step.isPageEndUlama && idx == step.focusVerseIndex,
              arabicFont: arabicFont,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryText: primaryText,
              accent: badgeColor,
            ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: onPlayChain,
          style: ElevatedButton.styleFrom(
            backgroundColor: isPlayingChain ? const Color(0xFFEF4444) : badgeColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: Icon(isPlayingChain ? Icons.stop_rounded : Icons.playlist_play_rounded),
          label: Text(
            isPlayingChain ? 'Zinciri Durdur' : 'Zinciri Sırayla Dinle',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(onPressed: onPreviousStep, child: const Text('Önceki Adım')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: onNextStep,
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                child: Text(step.stepNumber == step.totalSteps ? 'Perdeye Geç' : 'Sonraki Adım'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChainVerseTile extends StatelessWidget {
  final QuranAyatModel verse;
  final bool isFocus;
  final bool isUlamaNextPage;
  final String arabicFont;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color accent;

  const _ChainVerseTile({
    required this.verse,
    required this.isFocus,
    required this.isUlamaNextPage,
    required this.arabicFont,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isFocus ? accent.withValues(alpha: 0.08) : cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isFocus ? accent : borderStroke, width: isFocus ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isUlamaNextPage
                ? '📄 Sonraki Sayfa Başı (${verse.ayetId}. Ayet)'
                : '${verse.ayetId}. Ayet${isFocus ? ' · Odak' : ''}',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: accent),
          ),
          const SizedBox(height: 6),
          QuranStyleArabicText(
            text: verse.ayetText,
            textAlign: TextAlign.right,
            fontFamilyOverride: arabicFont,
            fontSize: 21,
            boldOverride: true,
            color: primaryText,
            height: 1.75,
          ),
        ],
      ),
    );
  }
}
