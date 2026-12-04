import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';
import 'editorial_share_parts.dart';

export 'editorial_share_parts.dart' show StudioThemeChip;

enum ShareAspectFormat { post4x5, story9x16 }

class MagazineQuoteCard extends StatelessWidget {
  const MagazineQuoteCard({
    super.key,
    required this.level,
    required this.sentence,
    required this.spec,
    required this.aspectFormat,
    required this.includeGlossary,
    this.dateLabel,
  });

  final PuzzleLevel level;
  final String sentence;
  final ShareCardThemeSpec spec;
  final ShareAspectFormat aspectFormat;
  final bool includeGlossary;
  final String? dateLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = aspectFormat == ShareAspectFormat.post4x5 ? 4 / 5 : 9 / 16;
    final isStory = aspectFormat == ShareAspectFormat.story9x16;

    return AspectRatio(
      aspectRatio: ratio,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: spec.accent.withValues(alpha: 0.4), width: 1.5),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [spec.bgStart, spec.bgEnd],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.85, -0.85),
                    radius: 1.15,
                    colors: [spec.glow, Colors.transparent],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: OrnamentalFramePainter(
                  accent: spec.accent,
                  hairline: spec.hairline,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isStory ? 26 : 24),
              child: _MagazineCardContent(
                level: level,
                sentence: sentence,
                spec: spec,
                isStory: isStory,
                includeGlossary: includeGlossary,
                dateLabel: dateLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MagazineCardContent extends StatelessWidget {
  const _MagazineCardContent({
    required this.level,
    required this.sentence,
    required this.spec,
    required this.isStory,
    required this.includeGlossary,
    this.dateLabel,
  });

  final PuzzleLevel level;
  final String sentence;
  final ShareCardThemeSpec spec;
  final bool isStory;
  final bool includeGlossary;
  final String? dateLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: spec.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: spec.accent.withValues(alpha: 0.4)),
              ),
              child: Text(
                dateLabel ?? spec.tagline,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: spec.accent,
                ),
              ),
            ),
            const Spacer(),
            Icon(Icons.auto_awesome_rounded, size: 15, color: spec.accent),
          ],
        ),
        const Spacer(flex: 2),
        Text(
          '“',
          style: TextStyle(
            fontFamily: AppTheme.serifFamily,
            fontSize: isStory ? 34 : 30,
            height: 0.7,
            fontWeight: FontWeight.w800,
            color: spec.accent.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 8),
        HighlightedQuoteText(
          level: level,
          sentence: sentence,
          spec: spec,
          fontSize: isStory ? 18 : 19,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(width: 28, height: 1.5, color: spec.accent),
            const SizedBox(width: 6),
            Text('✦', style: TextStyle(fontSize: 10, color: spec.accent)),
            const SizedBox(width: 6),
            Expanded(child: Container(height: 1, color: spec.hairline)),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          level.source.isNotEmpty
              ? '${level.author} • ${level.source}'
              : level.author,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: spec.muted,
          ),
        ),
        const Spacer(flex: 2),
        if (includeGlossary) GlossaryFooter(level: level, spec: spec),
        BrandSignatureBar(spec: spec),
      ],
    );
  }
}
