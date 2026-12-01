import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';

class TilavetVersesListTab extends ConsumerWidget {
  final TilavetSecdeItem? initialSecdeItem;
  final void Function(int page)? onNavigateToPage;
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;
  final Color emeraldGreen;

  const TilavetVersesListTab({
    super.key,
    required this.initialSecdeItem,
    required this.onNavigateToPage,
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
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      physics: const BouncingScrollPhysics(),
      itemCount: TilavetSecdesiData.allSecdeVerses.length,
      itemBuilder: (context, index) {
        final item = TilavetSecdesiData.allSecdeVerses[index];
        final isSelected = initialSecdeItem?.no == item.no;
        return _TilavetVerseItemCard(
          item: item,
          isSelected: isSelected,
          arabicFont: arabicFont,
          isDark: isDark,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          goldAccent: goldAccent,
          emeraldGreen: emeraldGreen,
          onOpenPage: () {
            Navigator.of(context).pop();
            onNavigateToPage?.call(item.page);
          },
        );
      },
    );
  }
}

class _TilavetVerseItemCard extends StatelessWidget {
  final TilavetSecdeItem item;
  final bool isSelected;
  final String arabicFont;
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldAccent;
  final Color emeraldGreen;
  final VoidCallback onOpenPage;

  const _TilavetVerseItemCard({
    required this.item,
    required this.isSelected,
    required this.arabicFont,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldAccent,
    required this.emeraldGreen,
    required this.onOpenPage,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? emeraldGreen.withValues(alpha: isDark ? 0.2 : 0.1)
              : cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? emeraldGreen
                : (isDark
                    ? Colors.white10
                    : Colors.black.withValues(alpha: 0.06)),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TilavetVerseHeaderRow(
              item: item,
              primaryTextColor: primaryTextColor,
              goldAccent: goldAccent,
              emeraldGreen: emeraldGreen,
              onOpenPage: onOpenPage,
            ),
            const SizedBox(height: 10),
            Text(
              QuranWordHighlighter.formatArabicTextForFont(
                item.arabicSnippet,
                arabicFont,
              ),
              style: TextStyle(
                fontFamily: arabicFont,
                fontSize: 18,
                height: 1.45,
                letterSpacing: -0.1,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 6),
            Text(
              '“${item.mealSnippet}”',
              style: TextStyle(
                fontSize: 12.5,
                color: secondaryTextColor,
                height: 1.35,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TilavetVerseHeaderRow extends StatelessWidget {
  final TilavetSecdeItem item;
  final Color primaryTextColor;
  final Color goldAccent;
  final Color emeraldGreen;
  final VoidCallback onOpenPage;

  const _TilavetVerseHeaderRow({
    required this.item,
    required this.primaryTextColor,
    required this.goldAccent,
    required this.emeraldGreen,
    required this.onOpenPage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: goldAccent.withValues(alpha: 0.2),
              ),
              child: Center(
                child: Text(
                  '${item.no}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: goldAccent,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${item.sureName} Sûresi, ${item.ayetId}. Âyet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primaryTextColor,
              ),
            ),
          ],
        ),
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onOpenPage,
          child: Text(
            'Sayfa ${item.page} →',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: emeraldGreen,
            ),
          ),
        ),
      ],
    );
  }
}
