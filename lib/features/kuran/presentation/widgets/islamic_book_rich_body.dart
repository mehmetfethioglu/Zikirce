import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../providers/kuran_providers.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_rich_text_span_builder.dart';

/// Külliyat okuyucuda tekil veya blok Arapça metinleri Mushaf hattı ve tecvid vurgusuyla render eder.
class IslamicBookUnifiedArabicText extends ConsumerWidget {
  final String rawArabic;
  final IslamicBookReaderSettings settings;
  final String? ayahNumber;
  final bool showStopMarker;
  final TextAlign textAlign;

  const IslamicBookUnifiedArabicText({
    super.key,
    required this.rawArabic,
    required this.settings,
    this.ayahNumber,
    this.showStopMarker = false,
    this.textAlign = TextAlign.right,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);

    return Text.rich(
      TextSpan(
        children: QuranWordHighlighter.buildHighlightedSpans(
          rawText: rawArabic,
          baseStyle: TextStyle(
            fontFamily: arabicFont,
            fontSize: settings.arabicFontSize,
            fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
            color: settings.textColor,
            height: 2.0,
          ),
          isDark: settings.isDarkTheme,
          enabled: true,
          fontFamily: arabicFont,
          isBold: isBoldArabic,
          ayahNumber: ayahNumber,
          showAyahStopMarker: showStopMarker,
        ),
      ),
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
    );
  }
}

/// Türkçe gövde metnini vurgulama, satır içi Arapça hat, bağımsız Arapça bloklar ve lügat vurgusuyla işler.
class IslamicBookRichBody extends ConsumerWidget {
  final String text;
  final IslamicBookReaderSettings settings;
  final List<BookHighlightItem> pageHighlights;
  final IslamicShelfBook book;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;

  const IslamicBookRichBody({
    super.key,
    required this.text,
    required this.settings,
    required this.pageHighlights,
    required this.book,
    required this.recognizerPool,
    required this.onLugatWordTap,
  });

  TextSpan _composeTurkishSpan(
    String content,
    TextStyle baseStyle,
    String arabicFont,
    bool isBoldArabic,
  ) {
    return IslamicBookRichTextSpanBuilder.composeSpans(
      text: content,
      baseStyle: baseStyle,
      pageHighlights: pageHighlights,
      settings: settings,
      arabicFontFamily: arabicFont,
      isBoldArabic: isBoldArabic,
      recognizerPool: recognizerPool,
      onLugatWordTap: onLugatWordTap,
    );
  }

  List<Widget> _collectMixedParagraphWidgets(
    List<String> paragraphs,
    TextStyle baseStyle,
    TextAlign textAlign,
    String arabicFont,
    bool isBoldArabic,
  ) {
    final children = <Widget>[];
    final trBuffer = <String>[];

    void flushTurkishBuffer() {
      if (trBuffer.isEmpty) return;
      final joined = trBuffer.join('\n\n');
      trBuffer.clear();
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text.rich(
            _composeTurkishSpan(joined, baseStyle, arabicFont, isBoldArabic),
            textAlign: textAlign,
          ),
        ),
      );
    }

    final arabicAlign = book.category == IslamicBookCategory.risale
        ? TextAlign.center
        : TextAlign.right;

    for (final para in paragraphs) {
      final trimmed = para.trim();
      if (trimmed.isEmpty) continue;
      if (IslamicBookRichTextSpanBuilder.isPureArabicParagraph(trimmed)) {
        flushTurkishBuffer();
        if (settings.showArabicText) {
          children.add(
            _StandaloneArabicParagraphCard(
              rawArabic: trimmed,
              settings: settings,
              textAlign: arabicAlign,
            ),
          );
        }
      } else {
        trBuffer.add(para);
      }
    }
    flushTurkishBuffer();
    return children;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (text.trim().isEmpty) return const SizedBox.shrink();

    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final baseStyle = IslamicBookReaderStyles.resolveTurkishFont(settings);
    final textAlign = settings.justifyText ? TextAlign.justify : TextAlign.left;

    final paragraphs = text.split(RegExp(r'\n{2,}'));
    final hasStandaloneArabic = paragraphs.any(
      IslamicBookRichTextSpanBuilder.isPureArabicParagraph,
    );
    if (!hasStandaloneArabic) {
      return Text.rich(
        _composeTurkishSpan(text, baseStyle, arabicFont, isBoldArabic),
        textAlign: textAlign,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _collectMixedParagraphWidgets(
        paragraphs,
        baseStyle,
        textAlign,
        arabicFont,
        isBoldArabic,
      ),
    );
  }
}

class _StandaloneArabicParagraphCard extends StatelessWidget {
  final String rawArabic;
  final IslamicBookReaderSettings settings;
  final TextAlign textAlign;

  const _StandaloneArabicParagraphCard({
    required this.rawArabic,
    required this.settings,
    required this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: settings.cardColor.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: settings.accentColor.withValues(alpha: 0.18),
          ),
        ),
        child: IslamicBookUnifiedArabicText(
          rawArabic: rawArabic,
          settings: settings,
          textAlign: textAlign,
        ),
      ),
    );
  }
}
