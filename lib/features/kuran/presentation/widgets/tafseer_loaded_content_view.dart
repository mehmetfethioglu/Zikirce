import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/services/tafseer_service.dart';

/// Loaded tafseer banner, optional author meal, and selectable paragraphs.
class TafseerLoadedContentView extends StatelessWidget {
  final TafseerEntryResult entry;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;
  final Color cardBg;
  final double fontSize;

  const TafseerLoadedContentView({
    super.key,
    required this.entry,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
    required this.cardBg,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final paragraphs = entry.tefsirText
        .split(RegExp(r'\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TafseerEntryHeaderBanner(
          entry: entry,
          textColor: textColor,
          subTextColor: subTextColor,
          accentColor: accentColor,
        ),
        const SizedBox(height: 16),
        if (entry.mealText.trim().isNotEmpty)
          _TafseerAuthorMealCard(
            rangeLabel: entry.rangeLabel,
            mealText: entry.mealText.trim(),
            cardBg: cardBg,
            accentColor: accentColor,
            textColor: textColor,
            fontSize: fontSize,
          ),
        for (final para in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: SelectableText(
              para,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: fontSize + 0.5,
                height: 1.72,
                color: textColor.withValues(alpha: 0.92),
              ),
            ),
          ),
      ],
    );
  }
}

class _TafseerEntryHeaderBanner extends StatelessWidget {
  final TafseerEntryResult entry;
  final Color textColor;
  final Color subTextColor;
  final Color accentColor;

  const _TafseerEntryHeaderBanner({
    required this.entry,
    required this.textColor,
    required this.subTextColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, size: 17, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.source.title} • ${entry.rangeLabel}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                Text(
                  entry.source.author,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: subTextColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tefsiri Kopyala',
            visualDensity: VisualDensity.compact,
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text:
                      '${entry.title} (${entry.source.title})\n\n${entry.tefsirText}',
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tefsir metni panoya kopyalandı.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: Icon(Icons.copy_rounded, size: 18, color: accentColor),
          ),
        ],
      ),
    );
  }
}

class _TafseerAuthorMealCard extends StatelessWidget {
  final String rangeLabel;
  final String mealText;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final double fontSize;

  const _TafseerAuthorMealCard({
    required this.rangeLabel,
    required this.mealText,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Müfessirin Âyet Meâli ($rangeLabel)',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            mealText,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              height: 1.58,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
