import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';

class TilavetHowToTab extends ConsumerWidget {
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;
  final Color emeraldGreen;

  const TilavetHowToTab({
    super.key,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldAccent,
    required this.emeraldGreen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: emeraldGreen.withValues(alpha: isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: emeraldGreen.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const Text('💡', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tilâvet secdesinde rükû ve selâm yoktur; doğrudan secdeye varılır ve bir kez secde yapılır.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFFB5EAD7)
                        : const Color(0xFF0F5132),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...TilavetSecdesiData.guideSteps.map(
          (step) => _TilavetStepCard(
            step: step,
            arabicFont: arabicFont,
            isDark: isDark,
            cardBg: cardBg,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            goldAccent: goldAccent,
            emeraldGreen: emeraldGreen,
          ),
        ),
      ],
    );
  }
}

class _TilavetStepCard extends StatelessWidget {
  final TilavetStep step;
  final String arabicFont;
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;
  final Color emeraldGreen;

  const _TilavetStepCard({
    required this.step,
    required this.arabicFont,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldAccent,
    required this.emeraldGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: emeraldGreen.withValues(alpha: 0.15),
                  ),
                  child: Center(
                    child: Text(step.icon, style: const TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${step.stepNumber}. Adım: ${step.title}',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              step.description,
              style: TextStyle(
                fontSize: 13.5,
                color: secondaryTextColor,
                height: 1.4,
              ),
            ),
            if (step.arabicText != null) ...[
              const SizedBox(height: 12),
              _TilavetStepArabicSnippet(
                arabicText: step.arabicText!,
                transliteration: step.transliteration,
                arabicFont: arabicFont,
                isDark: isDark,
                goldAccent: goldAccent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TilavetStepArabicSnippet extends StatelessWidget {
  final String arabicText;
  final String? transliteration;
  final String arabicFont;
  final bool isDark;
  final Color goldAccent;

  const _TilavetStepArabicSnippet({
    required this.arabicText,
    required this.transliteration,
    required this.arabicFont,
    required this.isDark,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF13161C) : const Color(0xFFF1F5F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF2A313D) : const Color(0xFFD6E2D9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            QuranWordHighlighter.formatArabicTextForFont(arabicText, arabicFont),
            style: TextStyle(
              fontFamily: arabicFont,
              fontSize: 22,
              height: 1.5,
              letterSpacing: -0.1,
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
          if (transliteration != null) ...[
            const SizedBox(height: 4),
            Text(
              transliteration!,
              style: TextStyle(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                color: goldAccent,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
