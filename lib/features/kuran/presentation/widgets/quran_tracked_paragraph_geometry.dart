import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';

/// Pure geometry and pill-painting helpers for [QuranTrackedParagraph].
abstract final class QuranTrackedParagraphGeometry {
  static List<Rect> mergeBoxesByLine(List<ui.TextBox> boxes) {
    final List<Rect> merged = <Rect>[];
    for (final ui.TextBox box in boxes) {
      final Rect r = box.toRect();
      if (r.width <= 0.01 || r.height <= 0.01) continue;
      int? matchIndex;
      for (int i = 0; i < merged.length; i++) {
        final Rect existing = merged[i];
        final double threshold = math.min(existing.height, r.height) * 0.5;
        if ((existing.center.dy - r.center.dy).abs() <= threshold) {
          matchIndex = i;
          break;
        }
      }
      if (matchIndex != null) {
        merged[matchIndex] = merged[matchIndex].expandToInclude(r);
      } else {
        merged.add(r);
      }
    }
    return merged;
  }

  static ({double? fontSize, double? lineHeight}) resolveActiveTypography(
    RenderParagraph paragraph,
    int offset,
  ) {
    final InlineSpan? span =
        paragraph.text.getSpanForPosition(TextPosition(offset: offset));
    final double? rawSize =
        span?.style?.fontSize ?? paragraph.text.style?.fontSize;
    if (rawSize == null || rawSize <= 0) {
      return (fontSize: null, lineHeight: null);
    }
    final double scaledFontSize = paragraph.textScaler.scale(rawSize);
    final double? styleHeight =
        span?.style?.height ?? paragraph.text.style?.height;
    final double? scaledLineHeight =
        (styleHeight != null && styleHeight > 0)
            ? scaledFontSize * styleHeight
            : null;
    return (fontSize: scaledFontSize, lineHeight: scaledLineHeight);
  }

  static List<Rect> computePillRects({
    required List<Rect> tightRects,
    required List<Rect> lineRects,
    required double? scaledFontSize,
    required double? scaledLineHeight,
    required bool isTvMode,
  }) {
    final List<Rect> pills = <Rect>[];
    final double hPad = isTvMode ? 7.5 : 6.0;

    for (final Rect tb in tightRects) {
      Rect lb = tb;
      if (lineRects.isNotEmpty) {
        double bestDist = double.infinity;
        for (final Rect candidate in lineRects) {
          final double dist = (candidate.center.dy - tb.center.dy).abs();
          if (dist < bestDist) {
            bestDist = dist;
            lb = candidate;
          }
        }
      }

      final double f = scaledFontSize ?? (tb.height * 0.65);
      final double effectiveLineHeight = scaledLineHeight != null
          ? math.min(lb.height, scaledLineHeight)
          : lb.height;
      final double idealHeight = math.min(tb.height + 6.0, f * 1.56 + 4.0);
      final double maxLineHeight =
          math.max(f * 1.15, effectiveLineHeight - 4.0);
      final double pillHeight = math.min(idealHeight, maxLineHeight);

      double pillTop = tb.center.dy - (pillHeight / 2.0);
      double pillBottom = pillTop + pillHeight;

      // Only clamp to lb when SkParagraph's lb reflects actual line bounds
      // (not inflated above scaledLineHeight by tall hhea metrics).
      if (lb.height >= pillHeight + 4.0 &&
          (scaledLineHeight == null || scaledLineHeight >= lb.height - 0.5)) {
        final double minTop = lb.top + 2.0;
        final double maxBottom = lb.bottom - 2.0;
        if (pillTop < minTop) {
          pillTop = minTop;
          pillBottom = pillTop + pillHeight;
        } else if (pillBottom > maxBottom) {
          pillBottom = maxBottom;
          pillTop = pillBottom - pillHeight;
        }
      }

      pills.add(
        Rect.fromLTRB(
          tb.left - hPad,
          pillTop,
          tb.right + hPad,
          pillBottom,
        ),
      );
    }

    return pills;
  }

  static Rect computeActiveWordRect({
    required List<Rect> tightRects,
    required List<Rect> pillRects,
    required bool isArrowMode,
    required bool isTvMode,
  }) {
    if (!isArrowMode && pillRects.isNotEmpty) {
      final Rect unionPill = pillRects.length == 1
          ? pillRects.first
          : pillRects.reduce((a, c) => a.expandToInclude(c));
      return Rect.fromLTRB(
        unionPill.left - 2.0,
        unionPill.top - 4.0,
        unionPill.right + 2.0,
        unionPill.bottom + 6.0,
      );
    }
    final Rect unionTight = tightRects.length == 1
        ? tightRects.first
        : tightRects.reduce((a, c) => a.expandToInclude(c));
    return Rect.fromLTRB(
      unionTight.left - 4.0,
      unionTight.top - 6.0,
      unionTight.right + 4.0,
      unionTight.bottom + (isTvMode ? 16.0 : 12.0),
    );
  }

  static void paintActiveWordPills({
    required Canvas canvas,
    required Offset offset,
    required List<Rect> pillRects,
    required bool isDark,
    required bool isTvMode,
  }) {
    final Color emeraldBg =
        isDark ? const Color(0xFF059669) : const Color(0xFF10B981);
    final BoxShadow pillShadow = BoxShadow(
      color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.50 : 0.60),
      blurRadius: 12.0,
      spreadRadius: 1.0,
      offset: const Offset(0, 2),
    );
    final Paint shadowPaint = pillShadow.toPaint();
    final Paint bgPaint = Paint()
      ..color = emeraldBg
      ..isAntiAlias = true;
    final double targetRadius = isTvMode ? 12.0 : 10.0;

    for (final Rect localPill in pillRects) {
      final Rect pillRect = localPill.shift(offset);
      final double radius = math.min(
        targetRadius,
        math.min(pillRect.width, pillRect.height) / 2.0,
      );
      final RRect pillRRect = RRect.fromRectAndRadius(
        pillRect,
        Radius.circular(radius),
      );
      final RRect shadowRRect = RRect.fromRectAndRadius(
        pillRect.inflate(pillShadow.spreadRadius).shift(pillShadow.offset),
        Radius.circular(radius + pillShadow.spreadRadius),
      );
      canvas.drawRRect(shadowRRect, shadowPaint);
      canvas.drawRRect(pillRRect, bgPaint);
    }
  }
}
