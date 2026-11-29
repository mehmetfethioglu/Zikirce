import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';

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
                painter: _OrnamentalFramePainter(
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

class _OrnamentalFramePainter extends CustomPainter {
  const _OrnamentalFramePainter({
    required this.accent,
    required this.hairline,
  });

  final Color accent;
  final Color hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = 12.0;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    final framePaint = Paint()
      ..color = hairline.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(18)),
      framePaint,
    );

    final cornerPaint = Paint()
      ..color = accent.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;
    const arm = 14.0;
    final corners = [
      (Offset(rect.left, rect.top), 1.0, 1.0),
      (Offset(rect.right, rect.top), -1.0, 1.0),
      (Offset(rect.left, rect.bottom), 1.0, -1.0),
      (Offset(rect.right, rect.bottom), -1.0, -1.0),
    ];
    for (final (origin, dx, dy) in corners) {
      canvas.drawLine(
        origin + Offset(dx * 6, dy * 6),
        origin + Offset(dx * (6 + arm), dy * 6),
        cornerPaint,
      );
      canvas.drawLine(
        origin + Offset(dx * 6, dy * 6),
        origin + Offset(dx * 6, dy * (6 + arm)),
        cornerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrnamentalFramePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.hairline != hairline;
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
        _HighlightedQuoteText(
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
        if (includeGlossary) _GlossaryFooter(level: level, spec: spec),
        _BrandSignatureBar(spec: spec),
      ],
    );
  }
}

class _HighlightedQuoteText extends StatelessWidget {
  const _HighlightedQuoteText({
    required this.level,
    required this.sentence,
    required this.spec,
    required this.fontSize,
  });

  final PuzzleLevel level;
  final String sentence;
  final ShareCardThemeSpec spec;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final segments = level.parseTemplateSegments();
    final hasValidTemplate = segments.any((s) => s.isPlaceholder);

    if (!hasValidTemplate) {
      return Text(
        sentence,
        style: TextStyle(
          fontFamily: AppTheme.serifFamily,
          fontSize: fontSize,
          height: 1.42,
          fontWeight: FontWeight.w700,
          color: spec.ink,
        ),
      );
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: AppTheme.serifFamily,
          fontSize: fontSize,
          height: 1.42,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: spec.ink,
        ),
        children: [
          for (final seg in segments)
            if (!seg.isPlaceholder)
              TextSpan(text: seg.text)
            else if (seg.wordIndex != null && seg.wordIndex! < level.words.length)
              TextSpan(
                text: level.words[seg.wordIndex!].surface,
                style: TextStyle(
                  color: spec.accent,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  decorationColor: spec.accent.withValues(alpha: 0.45),
                ),
              ),
        ],
      ),
    );
  }
}

class _BrandSignatureBar extends StatelessWidget {
  const _BrandSignatureBar({required this.spec});

  final ShareCardThemeSpec spec;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: spec.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: spec.accent.withValues(alpha: 0.7),
                width: 1.2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'cühela',
                style: TextStyle(
                  fontFamily: AppTheme.serifFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: spec.ink,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'karanlıktan hikmete',
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 0.6,
                  color: spec.muted,
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: spec.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Risale Lügat Oyunu',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: spec.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlossaryFooter extends StatelessWidget {
  const _GlossaryFooter({required this.level, required this.spec});

  final PuzzleLevel level;
  final ShareCardThemeSpec spec;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 1, color: spec.hairline),
        const SizedBox(height: 8),
        for (final w in level.words.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: RichText(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: TextStyle(fontSize: 10, color: spec.muted),
                children: [
                  TextSpan(
                    text: '${w.display} — ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: spec.ink,
                    ),
                  ),
                  TextSpan(text: w.clue),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class StudioThemeChip extends StatelessWidget {
  const StudioThemeChip({
    super.key,
    required this.spec,
    required this.owned,
    required this.selected,
    required this.onTap,
  });

  final ShareCardThemeSpec spec;
  final bool owned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.accentSoft : palette.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? palette.inkOutline : palette.border,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [spec.bgStart, spec.bgEnd]),
                border: Border.all(color: spec.hairline),
              ),
              child: !owned
                  ? Icon(Icons.lock_rounded, size: 12, color: spec.ink)
                  : null,
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? palette.ink : palette.ink,
                  ),
                ),
                Text(
                  owned ? (selected ? 'Seçili' : 'Hazır') : '${spec.price} puan',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: owned ? palette.inkMuted : palette.warm,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
