import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_page_palette.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'tilavet_secdesi_verse_info_header_meal.dart';
import 'tilavet_secdesi_verse_info_sections.dart';

/// Secde âyetinin bildirim balonuna dokunulduğunda açılan modern bilgi sayfası.
class TilavetSecdeVerseInfoSheet extends ConsumerWidget {
  final TilavetSecdeItem secdeItem;
  final String? mealText;
  final String? arabicText;
  final VoidCallback? onOpenGuide;

  const TilavetSecdeVerseInfoSheet({
    super.key,
    required this.secdeItem,
    this.mealText,
    this.arabicText,
    this.onOpenGuide,
  });

  static Future<void> show(
    BuildContext context, {
    required TilavetSecdeItem secdeItem,
    String? mealText,
    String? arabicText,
    void Function(int page)? onNavigateToPage,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => TilavetSecdeVerseInfoSheet(
        secdeItem: secdeItem,
        mealText: mealText,
        arabicText: arabicText,
        onOpenGuide: () {
          Navigator.of(sheetContext).pop();
          if (context.mounted) {
            TilavetSecdesiGuideSheet.show(
              context,
              initialSecdeItem: secdeItem,
              onNavigateToPage: onNavigateToPage,
            );
          }
        },
      ),
    );
  }

  String _resolveMealText() {
    final cleaned = MushafPageHelpers.stripHtmlTags(mealText ?? '');
    return cleaned.isNotEmpty ? cleaned : secdeItem.mealSnippet;
  }

  String _resolveArabicText() {
    final trimmed = (arabicText ?? '').trim();
    return trimmed.isNotEmpty ? trimmed : secdeItem.arabicSnippet;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = TilavetSecdeInfoPalette.of(isDark);
    final arabicFont = ref.watch(arabicFontFamilyProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: palette.sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            TilavetSecdeInfoHeroHeader(
              secdeItem: secdeItem,
              isDark: isDark,
              palette: palette,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                physics: const BouncingScrollPhysics(),
                children: [
                  TilavetSecdeVerseMealCard(
                    arabicText: _resolveArabicText(),
                    mealText: _resolveMealText(),
                    arabicFont: arabicFont,
                    palette: palette,
                  ),
                  const SizedBox(height: 12),
                  TilavetSecdeHikmetSection(palette: palette),
                  const SizedBox(height: 12),
                  TilavetSecdeHukumSection(palette: palette),
                ],
              ),
            ),
            TilavetSecdeInfoFooterBar(
              palette: palette,
              onOpenGuide: onOpenGuide,
              onClose: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alt kısımda yer alan Secde Rehberi ve Kapat buton çubuğu.
class TilavetSecdeInfoFooterBar extends StatelessWidget {
  final TilavetSecdeInfoPalette palette;
  final VoidCallback? onOpenGuide;
  final VoidCallback onClose;

  const TilavetSecdeInfoFooterBar({
    super.key,
    required this.palette,
    required this.onOpenGuide,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: palette.cardBg,
        border: Border(top: BorderSide(color: palette.borderColor)),
      ),
      child: Row(
        children: [
          if (onOpenGuide != null) ...[
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.emerald,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onOpenGuide,
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: const Text(
                  'Nasıl Yapılır? & Secde Rehberi',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.primaryText,
              side: BorderSide(color: palette.borderColor),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onClose,
            child: const Text(
              'Kapat',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
