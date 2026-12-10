import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/hifz_workshop_engine.dart';

/// Stage 4: Progressive Mushaf curtain with tap-to-peek and automatic mistake logging.
class HifzWorkshopMaskView extends StatelessWidget {
  final List<QuranAyatModel> verses;
  final HifzMaskLevel maskLevel;
  final Set<String> revealedWordKeys;
  final Set<int> mistakeAyahs;
  final String arabicFont;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color secondaryText;
  final Color accent;
  final ValueChanged<HifzMaskLevel> onMaskLevelChanged;
  final void Function(int ayahId, String wordKey) onRevealWord;
  final VoidCallback onResetMasks;
  final ValueChanged<QuranAyatModel> onPlayHintAudio;
  final VoidCallback onFinishAndRate;

  const HifzWorkshopMaskView({
    super.key,
    required this.verses,
    required this.maskLevel,
    required this.revealedWordKeys,
    required this.mistakeAyahs,
    required this.arabicFont,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.secondaryText,
    required this.accent,
    required this.onMaskLevelChanged,
    required this.onRevealWord,
    required this.onResetMasks,
    required this.onPlayHintAudio,
    required this.onFinishAndRate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: HifzMaskLevel.values.map((level) {
            final selected = level == maskLevel;
            return ChoiceChip(
              label: Text(level.label, style: const TextStyle(fontSize: 11.5)),
              selected: selected,
              selectedColor: accent.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? accent : primaryText,
              ),
              onSelected: (_) => onMaskLevelChanged(level),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: mistakeAyahs.isEmpty
                ? accent.withValues(alpha: 0.1)
                : const Color(0xFFF59E0B).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mistakeAyahs.isEmpty
                      ? 'Ezberden oku; takıldığın kelimeye dokunarak ipucu aç.'
                      : '⚠️ ${mistakeAyahs.length} ayette takılma işaretlendi (FSRS & Hata kaydına işlenecek)',
                  key: const Key('hifz_mask_mistake_banner'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: mistakeAyahs.isEmpty ? accent : const Color(0xFFD97706),
                  ),
                ),
              ),
              TextButton(
                onPressed: onResetMasks,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Sıfırla', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final v in verses)
          _MaskedVerseCard(
            verse: v,
            maskLevel: maskLevel,
            revealedWordKeys: revealedWordKeys,
            hasMistake: mistakeAyahs.contains(v.ayetId),
            arabicFont: arabicFont,
            isDark: isDark,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryText: primaryText,
            accent: accent,
            onRevealWord: onRevealWord,
            onPlayHintAudio: () => onPlayHintAudio(v),
          ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          key: const Key('hifz_finish_arz_btn'),
          onPressed: onFinishAndRate,
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.verified_rounded, size: 18),
          label: const Text(
            'Arzı Tamamla & FSRS Kaydet',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _MaskedVerseCard extends StatelessWidget {
  final QuranAyatModel verse;
  final HifzMaskLevel maskLevel;
  final Set<String> revealedWordKeys;
  final bool hasMistake;
  final String arabicFont;
  final bool isDark;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryText;
  final Color accent;
  final void Function(int ayahId, String wordKey) onRevealWord;
  final VoidCallback onPlayHintAudio;

  const _MaskedVerseCard({
    required this.verse,
    required this.maskLevel,
    required this.revealedWordKeys,
    required this.hasMistake,
    required this.arabicFont,
    required this.isDark,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryText,
    required this.accent,
    required this.onRevealWord,
    required this.onPlayHintAudio,
  });

  @override
  Widget build(BuildContext context) {
    final words = verse.ayetText
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().isNotEmpty)
        .toList();
    final hiddenBg = isDark ? const Color(0xFF283630) : const Color(0xFFE5EFEA);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasMistake ? const Color(0xFFF59E0B) : borderStroke,
          width: hasMistake ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${verse.ayetId}. Ayet${hasMistake ? ' · ⚠️ Takılma' : ''}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: hasMistake ? const Color(0xFFD97706) : accent,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(Icons.headphones_rounded, size: 18, color: accent),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: 'Sesli İpucu',
                onPressed: onPlayHintAudio,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 6,
              runSpacing: 8,
              alignment: WrapAlignment.start,
              children: List<Widget>.generate(words.length, (i) {
                final key = '${verse.sureId}_${verse.ayetId}_$i';
                final startsHidden = HifzWorkshopEngine.shouldMaskWord(
                  wordIndex: i,
                  totalWords: words.length,
                  level: maskLevel,
                );
                final isHidden = startsHidden && !revealedWordKeys.contains(key);
                if (!isHidden) {
                  final wasRevealed = startsHidden && revealedWordKeys.contains(key);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: wasRevealed
                        ? BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          )
                        : null,
                    child: QuranStyleArabicText(
                      text: words[i],
                      fontFamilyOverride: arabicFont,
                      fontSize: 21,
                      boldOverride: true,
                      color: primaryText,
                      height: 1.5,
                    ),
                  );
                }
                return InkWell(
                  key: Key('hifz_masked_word_$key'),
                  onTap: () {
                    HapticService.selectionClick();
                    onRevealWord(verse.ayetId, key);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: hiddenBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      '•••',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
