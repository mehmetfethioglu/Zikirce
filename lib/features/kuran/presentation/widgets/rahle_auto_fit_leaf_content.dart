import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'rahle_page_text_chunker.dart';

/// Bir [RahleSpreadLeafData] nesnesini dikey kaydırma olmadan,
/// yüksekliğe göre otomatik ölçeklenen tipografi ve Osmanlı serlevhasıyla çizen bileşen.
class RahleAutoFitLeafContent extends StatelessWidget {
  final RahleSpreadLeafData leaf;
  final Color paperColor;
  final Color inkColor;
  final Color accentColor;
  final bool isDark;
  final double baseFontSize;
  final String arabicFontFamily;

  const RahleAutoFitLeafContent({
    super.key,
    required this.leaf,
    this.paperColor = const Color(0xFFF6EFE0),
    this.inkColor = const Color(0xFF231911),
    this.accentColor = const Color(0xFFC59B27),
    this.isDark = false,
    this.baseFontSize = 19.0,
    this.arabicFontFamily = 'AmasyaAbay',
  });

  double _computeOptimalFontSize({
    required double maxWidth,
    required double maxHeight,
    required int charCount,
    required bool hasArabic,
  }) {
    if (charCount <= 0) return baseFontSize;
    final area = (maxWidth * maxHeight).clamp(40000.0, 1200000.0);
    final density = area / charCount.clamp(120, 1800);
    final rawSize = math.sqrt(density) * 0.44;
    final minSize = hasArabic ? 13.5 : 14.0;
    final maxSize = (baseFontSize + 5.0).clamp(18.0, 26.0);
    return rawSize.clamp(minSize, maxSize);
  }

  @override
  Widget build(BuildContext context) {
    final hasHeader = leaf.headerTitle.trim().isNotEmpty ||
        leaf.subtitle.trim().isNotEmpty;
    final hasArabic = leaf.arabicText.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasHeader) ...[
            _RahleOttomanHeaderBanner(
              title: leaf.headerTitle,
              subtitle: leaf.subtitle,
              leafIndex: leaf.leafIndex,
              totalLeaves: leaf.totalLeavesForPage,
              accentColor: accentColor,
              inkColor: inkColor,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
          ],
          if (hasArabic) ...[
            _RahleArabicVerseBox(
              arabicText: leaf.arabicText,
              arabicFontFamily: arabicFontFamily,
              baseFontSize: baseFontSize,
              accentColor: accentColor,
              inkColor: inkColor,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fontSize = _computeOptimalFontSize(
                  maxWidth: constraints.maxWidth,
                  maxHeight: constraints.maxHeight,
                  charCount: leaf.bodyText.length,
                  hasArabic: hasArabic,
                );
                return Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    leaf.bodyText,
                    textAlign: TextAlign.justify,
                    softWrap: true,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      fontSize: fontSize,
                      height: 1.56,
                      color: inkColor,
                      letterSpacing: 0.15,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          _RahleLeafFooterBar(
            leaf: leaf,
            accentColor: accentColor,
            inkColor: inkColor,
          ),
        ],
      ),
    );
  }
}

class _RahleArabicVerseBox extends StatelessWidget {
  final String arabicText;
  final String arabicFontFamily;
  final double baseFontSize;
  final Color accentColor;
  final Color inkColor;
  final bool isDark;

  const _RahleArabicVerseBox({
    required this.arabicText,
    required this.arabicFontFamily,
    required this.baseFontSize,
    required this.accentColor,
    required this.inkColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.10 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 1.1),
      ),
      child: Text(
        arabicText,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        maxLines: 5,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: arabicFontFamily,
          fontSize: (baseFontSize + 6).clamp(20.0, 30.0),
          height: 1.75,
          color: inkColor,
        ),
      ),
    );
  }
}

class _RahleOttomanHeaderBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final int leafIndex;
  final int totalLeaves;
  final Color accentColor;
  final Color inkColor;
  final bool isDark;

  const _RahleOttomanHeaderBanner({
    required this.title,
    required this.subtitle,
    required this.leafIndex,
    required this.totalLeaves,
    required this.accentColor,
    required this.inkColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: isDark ? 0.18 : 0.14),
            accentColor.withValues(alpha: isDark ? 0.06 : 0.04),
            accentColor.withValues(alpha: isDark ? 0.18 : 0.14),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.48), width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 15, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title.trim().isNotEmpty)
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: inkColor, letterSpacing: 0.3),
                  ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: inkColor.withValues(alpha: 0.72)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (totalLeaves > 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(999)),
              child: Text('$leafIndex/$totalLeaves', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: inkColor)),
            )
          else
            Icon(Icons.auto_awesome, size: 15, color: accentColor),
        ],
      ),
    );
  }
}

class _RahleLeafFooterBar extends StatelessWidget {
  final RahleSpreadLeafData leaf;
  final Color accentColor;
  final Color inkColor;

  const _RahleLeafFooterBar({
    required this.leaf,
    required this.accentColor,
    required this.inkColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leaf.footerReference.trim().isNotEmpty)
          Expanded(
            child: Text(
              leaf.footerReference,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: inkColor.withValues(alpha: 0.68)),
            ),
          )
        else
          const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accentColor.withValues(alpha: 0.45), width: 1.0),
          ),
          child: Text(
            leaf.leafBadgeLabel,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: inkColor),
          ),
        ),
      ],
    );
  }
}
