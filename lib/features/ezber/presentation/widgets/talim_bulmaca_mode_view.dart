import 'package:flutter/material.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Word puzzle / scramble mode view for interactive talim.
class TalimBulmacaModeView extends StatelessWidget {
  final List<String> constructedWords;
  final List<String> wordPool;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final String arabicFont;
  final ValueChanged<String> onConstructedWordTapped;
  final ValueChanged<String> onWordPoolTapped;

  const TalimBulmacaModeView({
    super.key,
    required this.constructedWords,
    required this.wordPool,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.arabicFont,
    required this.onConstructedWordTapped,
    required this.onWordPoolTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _BulmacaInstructionPill(),
        const SizedBox(height: 16),
        _BulmacaConstructedCard(
          constructedWords: constructedWords,
          cardBg: cardBg,
          secondaryTextColor: secondaryTextColor,
          arabicFont: arabicFont,
          onConstructedWordTapped: onConstructedWordTapped,
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            '👇 Sıradaki Kelimeye Dokunun:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: secondaryTextColor,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _BulmacaWordPoolCard(
          wordPool: wordPool,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryTextColor: primaryTextColor,
          arabicFont: arabicFont,
          onWordPoolTapped: onWordPoolTapped,
        ),
      ],
    );
  }
}

class _BulmacaInstructionPill extends StatelessWidget {
  const _BulmacaInstructionPill();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.3),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.format_list_numbered_rtl_rounded,
              color: Color(0xFF10B981),
              size: 16,
            ),
            SizedBox(width: 6),
            Text(
              'Kelimeleri Orijinal Sırasıyla Diziniz',
              style: TextStyle(
                color: Color(0xFF10B981),
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulmacaConstructedCard extends StatelessWidget {
  final List<String> constructedWords;
  final Color cardBg;
  final Color secondaryTextColor;
  final String arabicFont;
  final ValueChanged<String> onConstructedWordTapped;

  const _BulmacaConstructedCard({
    required this.constructedWords,
    required this.cardBg,
    required this.secondaryTextColor,
    required this.arabicFont,
    required this.onConstructedWordTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF10B981), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.1),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            constructedWords.isEmpty
                ? 'Dizilen Kelimeler Burada Belirecektir'
                : 'Oluşturulan Metin (Geri almak için kelimeye dokunun):',
            style: TextStyle(
              fontSize: 11,
              color: secondaryTextColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: constructedWords.map((word) {
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onConstructedWordTapped(word),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: QuranStyleArabicText(
                        text: word,
                        fontFamilyOverride: arabicFont,
                        fontSize: 20,
                        height: 1.45,
                        boldOverride: true,
                        highlightDivineOverride: false,
                        color: Colors.white,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BulmacaWordPoolCard extends StatelessWidget {
  final List<String> wordPool;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final String arabicFont;
  final ValueChanged<String> onWordPoolTapped;

  const _BulmacaWordPoolCard({
    required this.wordPool,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.arabicFont,
    required this.onWordPoolTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderStroke),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: wordPool.map((word) {
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onWordPoolTapped(word),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: QuranStyleArabicText(
                    text: word,
                    fontFamilyOverride: arabicFont,
                    fontSize: 22,
                    height: 1.5,
                    boldOverride: true,
                    color: primaryTextColor,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
