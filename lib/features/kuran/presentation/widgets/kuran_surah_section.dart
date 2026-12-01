import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../providers/kuran_providers.dart';

class KuranSurahSection extends StatelessWidget {
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color cardBg;
  final Color borderStroke;
  final Color accentGreen;
  final VoidCallback onSearchSurah;
  final ValueChanged<SureItem> onOpenSurah;

  const KuranSurahSection({
    super.key,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.cardBg,
    required this.borderStroke,
    required this.accentGreen,
    required this.onSearchSurah,
    required this.onOpenSurah,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.l10n.quranPageSurahs,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: primaryTextColor,
              ),
            ),
            InkWell(
              onTap: onSearchSurah,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accentGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 14, color: accentGreen),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.quranPageSearchSurah,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 156,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 186,
            ),
            itemCount: SurahDataProvider.surahs.length,
            itemBuilder: (_, index) {
              final surah = SurahDataProvider.surahs[index];
              return KuranSurahCard(
                surah: surah,
                cardBg: cardBg,
                borderStroke: borderStroke,
                accentColor: accentGreen,
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                onTap: () => onOpenSurah(surah),
              );
            },
          ),
        ),
      ],
    );
  }
}

class KuranSurahCard extends ConsumerWidget {
  final SureItem surah;
  final Color cardBg;
  final Color borderStroke;
  final Color accentColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const KuranSurahCard({
    super.key,
    required this.surah,
    required this.cardBg,
    required this.borderStroke,
    required this.accentColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fontFamily = ref.watch(arabicFontFamilyProvider);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 176,
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderStroke),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: borderStroke.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${surah.id}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SurahCardInfoColumn(
                  surah: surah,
                  fontFamily: fontFamily,
                  accentColor: accentColor,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahCardInfoColumn extends StatelessWidget {
  final SureItem surah;
  final String fontFamily;
  final Color accentColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _SurahCardInfoColumn({
    required this.surah,
    required this.fontFamily,
    required this.accentColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                surah.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
            ),
            if (surah.nameArabic.isNotEmpty)
              Text(
                QuranWordHighlighter.formatArabicTextForFont(
                  surah.nameArabic,
                  fontFamily,
                ),
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Text(
              '${surah.ayetSayisi} Âyet',
              style: TextStyle(fontSize: 9.5, color: secondaryTextColor),
            ),
            Text(
              ' • ',
              style: TextStyle(fontSize: 9.5, color: secondaryTextColor),
            ),
            Text(
              'S. ${surah.startPage}',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
