import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'mushaf_ayah_span_composer.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Tahrir stili akıcı kitap okuma modunda sûre meâl grubu.
class MushafFlowingBookMealGroup extends StatelessWidget {
  final QuranPageData pageData;
  final List<QuranAyatModel> group;
  final Map<String, String> customMealsByKey;
  final MushafRecognizerPool recognizerPool;
  final bool isDark;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;
  final Color tezhipGold;
  final double mealFontSize;
  final void Function(QuranAyatModel ayat, MealAyatModel? builtIn) onTapAyah;

  const MushafFlowingBookMealGroup({
    super.key,
    required this.pageData,
    required this.group,
    required this.customMealsByKey,
    required this.recognizerPool,
    required this.isDark,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
    required this.tezhipGold,
    required this.mealFontSize,
    required this.onTapAyah,
  });

  List<InlineSpan> _composeVerseSpans(
    BuildContext context,
    QuranAyatModel ayat,
  ) {
    final key = '${ayat.sureId}:${ayat.ayetId}';
    final builtIn = pageData.mealAyats.cast<MealAyatModel?>().firstWhere(
          (m) => m?.sureId == ayat.sureId && m?.ayetId == ayat.ayetId,
          orElse: () => null,
        );
    final mealText = customMealsByKey[key] ?? builtIn?.ayetText ?? '';
    final recognizer = recognizerPool.create(() => onTapAyah(ayat, builtIn));
    final secdeItem =
        TilavetSecdesiData.getSecdeForVerse(ayat.sureId, ayat.ayetId);
    final isSecde = secdeItem != null;
    final secdeBg = isSecde
        ? (isDark
            ? const Color(0xFFB45309).withValues(alpha: 0.18)
            : const Color(0xFFF59E0B).withValues(alpha: 0.14))
        : null;

    return <InlineSpan>[
      TextSpan(
        text: '(${ayat.ayetId}) ',
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: mealFontSize - 2.0,
          fontWeight: FontWeight.w800,
          color: isSecde
              ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
              : headerFooterTextColor,
          backgroundColor: secdeBg,
        ),
        recognizer: recognizer,
      ),
      TextSpan(
        text: '$mealText ',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: mealFontSize + 0.5,
          height: 1.78,
          color: primaryTextColor,
          backgroundColor: secdeBg,
        ),
        recognizer: recognizer,
      ),
      if (secdeItem != null)
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: ZikirceSecdeInlineBadge(
            isDark: isDark,
            compact: true,
            label: '${secdeItem.no}. Secde Âyeti',
            onTap: () => TilavetSecdesiGuideSheet.show(
              context,
              initialSecdeItem: secdeItem,
            ),
          ),
        ),
      const TextSpan(text: ' '),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tezhipGold.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              children:
                  group.expand((a) => _composeVerseSpans(context, a)).toList(),
            ),
            textAlign: TextAlign.justify,
          ),
          const SizedBox(height: 10),
          Text(
            'İpucu: Herhangi bir âyetin tefsirini, meâl karşılaştırmasını veya paylaşım kartını açmak için âyet metnine dokunun.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontStyle: FontStyle.italic,
              color: secondaryTextColor.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}
