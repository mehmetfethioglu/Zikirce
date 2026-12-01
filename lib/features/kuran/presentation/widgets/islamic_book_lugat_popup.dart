import 'package:flutter/material.dart';

import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';
import 'islamic_book_lugat_popup_sections.dart';

/// Risale-i Nur Büyük Lügati kelime mânâsı açılır penceresini ölçek/solma animasyonuyla gösterir.
Future<void> showRisaleLugatPopupDialog({
  required BuildContext context,
  required RisaleLugatEntry entry,
  required String surfaceText,
  required IslamicShelfBook book,
  required IslamicBookReaderSettings settings,
  required String arabicFontFamily,
  required VoidCallback onShareWord,
  required ValueChanged<String> onOpenFullSearch,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Risale-i Nur Lügati',
    barrierColor: Colors.black.withValues(alpha: 0.58),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, anim1, anim2) {
      return Center(
        child: RisaleLugatWordPopupDialog(
          entry: entry,
          surfaceText: surfaceText,
          book: book,
          settings: settings,
          arabicFontFamily: arabicFontFamily,
          onShareWord: () {
            Navigator.of(ctx).pop();
            onShareWord();
          },
          onOpenFullSearch: (query) {
            Navigator.of(ctx).pop();
            onOpenFullSearch(query);
          },
        ),
      );
    },
    transitionBuilder: (ctx, anim1, anim2, child) {
      final curved = CurvedAnimation(
        parent: anim1,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: anim1,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Risale-i Nur Lügati tekil madde mânâsı, iktibas ve hızlı aksiyon penceresi.
class RisaleLugatWordPopupDialog extends StatelessWidget {
  final RisaleLugatEntry entry;
  final String surfaceText;
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final String arabicFontFamily;
  final VoidCallback onShareWord;
  final ValueChanged<String> onOpenFullSearch;

  const RisaleLugatWordPopupDialog({
    super.key,
    required this.entry,
    required this.surfaceText,
    required this.book,
    required this.settings,
    required this.arabicFontFamily,
    required this.onShareWord,
    required this.onOpenFullSearch,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = settings.isDarkTheme;
    final bgColor = isDark ? const Color(0xFF15201D) : const Color(0xFFFBF3E2);
    final cardColor =
        isDark ? const Color(0xFF1E2D29) : const Color(0xFFF5E8CE);
    final textColor =
        isDark ? const Color(0xFFF4EFE6) : const Color(0xFF231810);
    final subColor = textColor.withValues(alpha: 0.68);
    const goldColor = Color(0xFFD4AF37);

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: goldColor.withValues(alpha: 0.55),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.42),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LugatPopupHeader(
                  entry: entry,
                  surfaceText: surfaceText,
                  arabicFontFamily: arabicFontFamily,
                  isDark: isDark,
                  cardColor: cardColor,
                  textColor: textColor,
                  goldColor: goldColor,
                  onClose: () => Navigator.of(context).pop(),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LugatPopupMeaningsSection(
                          bullets: entry.meaningBullets,
                          isDark: isDark,
                          cardColor: cardColor,
                          textColor: textColor,
                          goldColor: goldColor,
                        ),
                        LugatPopupQuoteAndMetaSection(
                          risaleQuote: entry.risaleQuote,
                          isDark: isDark,
                          subColor: subColor,
                          goldColor: goldColor,
                        ),
                      ],
                    ),
                  ),
                ),
                LugatPopupActionFooter(
                  entry: entry,
                  cardColor: cardColor,
                  textColor: textColor,
                  goldColor: goldColor,
                  onShareWord: onShareWord,
                  onOpenFullSearch: onOpenFullSearch,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
