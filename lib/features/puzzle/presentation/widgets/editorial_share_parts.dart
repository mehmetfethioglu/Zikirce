import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';

class OrnamentalFramePainter extends CustomPainter {
  const OrnamentalFramePainter({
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
  bool shouldRepaint(covariant OrnamentalFramePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.hairline != hairline;
}

class HighlightedQuoteText extends StatelessWidget {
  const HighlightedQuoteText({
    super.key,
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

class BrandSignatureBar extends StatelessWidget {
  const BrandSignatureBar({super.key, required this.spec});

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

class GlossaryFooter extends StatelessWidget {
  const GlossaryFooter({super.key, required this.level, required this.spec});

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
                    color: palette.ink,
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
