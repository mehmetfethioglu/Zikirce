import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../domain/content_block.dart';
import '../domain/paddle_ocr_models.dart';
import 'encoding_normalizer.dart';
import 'text_segmenter.dart';

/// Assembled reflow output produced by [PaddleLayoutReflowAssembler].
@immutable
class PaddleAssembledPage {
  final List<ContentBlock> blocks;
  final List<PageFootnote> footnotes;
  final String rawText;
  final bool hasVisualOrArabic;

  const PaddleAssembledPage({
    required this.blocks,
    required this.footnotes,
    required this.rawText,
    required this.hasVisualOrArabic,
  });
}

class _PositionedEntry {
  final double sortY;
  final int colGroup;
  final ContentBlock block;
  final String rawText;
  const _PositionedEntry(this.sortY, this.colGroup, this.block, this.rawText);
}

/// Faz 1 Strangler-Fig layout & reflow assembler for `PP-DocLayout-S` + `PP-OCRv5`.
class PaddleLayoutReflowAssembler {
  const PaddleLayoutReflowAssembler._();

  static final RegExp _arabicScriptRegex = RegExp(r'[\u0600-\u06FF]');
  static final RegExp _latinWordRegex = RegExp(r'[a-zA-ZçğıöşüÇĞİÖŞÜ]{3,}');
  static final RegExp _dehyphenateNextRegex = RegExp(r'^[a-zçğıöşüâîû]');
  static final RegExp _pageNumRegex = RegExp(r'^[\divxlcdmIVXLCDM\-\.\s/]+$');

  /// Filters low-confidence visual/decoration regions and suppresses overlapping
  /// duplicate boxes via IoU + containment NMS.
  static List<PaddleLayoutBox> deduplicateLayoutBoxes(
    List<PaddleLayoutBox> boxes, {
    double visualMinScore = 0.55,
  }) {
    if (boxes.isEmpty) return const [];
    final filtered = boxes.where((b) {
      if ((b.category.isVisualRegion || b.category.isIgnoredDecoration) &&
          b.score < visualMinScore) {
        return false;
      }
      return b.bounds.width >= 4 && b.bounds.height >= 4;
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final accepted = <PaddleLayoutBox>[];
    for (final candidate in filtered) {
      if (!_isSuppressed(candidate, accepted)) accepted.add(candidate);
    }
    return accepted;
  }

  static bool _isSuppressed(PaddleLayoutBox cand, List<PaddleLayoutBox> accepted) {
    for (final ex in accepted) {
      final iou = _computeIoU(cand.bounds, ex.bounds);
      final contain = _containmentRatio(cand.bounds, ex.bounds);
      final sameGroup = ex.category.isVisualRegion == cand.category.isVisualRegion;
      if (iou >= 0.50 || (sameGroup && contain >= 0.80)) return true;
      if (cand.category.isVisualRegion && !ex.category.isVisualRegion && iou >= 0.45 && ex.score >= 0.60) {
        return true;
      }
    }
    return false;
  }

  /// Orders layout boxes while only engaging two-column reading flow when both
  /// halves exhibit genuine column density and horizontal separation.
  static ({List<PaddleLayoutBox> ordered, bool hasTwoColumns})
      orderLayoutBoxesForReadingFlow(List<PaddleLayoutBox> boxes, double pageWidth, double pageHeight) {
    if (boxes.length <= 1 || pageWidth <= 0) {
      final sorted = List<PaddleLayoutBox>.from(boxes)..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      return (ordered: sorted, hasTwoColumns: false);
    }

    final midX = pageWidth * 0.5;
    final left = <PaddleLayoutBox>[];
    final right = <PaddleLayoutBox>[];
    final spanning = <PaddleLayoutBox>[];
    final bottomNotes = <PaddleLayoutBox>[];

    for (final box in boxes) {
      if (box.category.isIgnoredDecoration) continue;
      if (box.category.isFootnote && box.bounds.top >= pageHeight * 0.65) {
        bottomNotes.add(box);
      } else if (_isSpanningBox(box, midX, pageWidth)) {
        spanning.add(box);
      } else if (box.bounds.center.dx <= midX) {
        left.add(box);
      } else {
        right.add(box);
      }
    }

    if (!_isGenuineTwoColumn(left, right, pageWidth, pageHeight)) {
      final combined = [...spanning, ...left, ...right]
        ..sort((a, b) {
          final dy = a.bounds.top.compareTo(b.bounds.top);
          return dy != 0 ? dy : a.bounds.left.compareTo(b.bounds.left);
        });
      bottomNotes.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      return (ordered: [...combined, ...bottomNotes], hasTwoColumns: false);
    }

    for (final list in [spanning, left, right, bottomNotes]) {
      list.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    }
    final bodyMinTop = math.min(left.first.bounds.top, right.first.bounds.top);
    final topSpans = spanning.where((s) => s.bounds.top <= bodyMinTop + 12.0);
    final botSpans = spanning.where((s) => s.bounds.top > bodyMinTop + 12.0);
    return (ordered: [...topSpans, ...left, ...right, ...botSpans, ...bottomNotes], hasTwoColumns: true);
  }

  /// Clusters horizontally fragmented DBNet boxes on the same visual row, sorts
  /// fragments left-to-right (or right-to-left for Arabic), and de-hyphenates.
  static String joinClusteredLines(
    List<PaddleRecognizedLine> lines,
    String Function(PaddleRecognizedLine) normalize, {
    required bool isRtl,
  }) {
    if (lines.isEmpty) return '';
    final ySorted = List<PaddleRecognizedLine>.from(lines)
      ..sort((a, b) => a.bounds.center.dy.compareTo(b.bounds.center.dy));

    final bands = <List<PaddleRecognizedLine>>[];
    for (final line in ySorted) {
      if (bands.isNotEmpty && _sameVisualRow(bands.last.first.bounds, line.bounds)) {
        bands.last.add(line);
      } else {
        bands.add([line]);
      }
    }

    final sb = StringBuffer();
    for (final band in bands) {
      band.sort((a, b) => isRtl ? b.bounds.right.compareTo(a.bounds.right) : a.bounds.left.compareTo(b.bounds.left));
      final rowText = [for (final f in band) if (normalize(f).isNotEmpty) normalize(f)].join(' ');
      if (rowText.isEmpty) continue;
      if (sb.isEmpty) {
        sb.write(rowText);
        continue;
      }
      final cur = sb.toString();
      if (cur.endsWith('-') && !cur.endsWith(' -') && _dehyphenateNextRegex.hasMatch(rowText)) {
        sb..clear()..write(cur.substring(0, cur.length - 1))..write(rowText);
      } else {
        sb..write(' ')..write(rowText);
      }
    }
    return sb.toString().replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  /// Combines deduplicated layout regions, line-clustered text, and positionally
  /// anchored leftover lines into structured [ContentBlock] items.
  static PaddleAssembledPage assembleBlocks({
    required PaddlePageOcrOutput output,
    String? opticalAlphaMaskPath,
    double visualMinScore = 0.55,
  }) {
    final pageW = output.imageWidth.toDouble();
    final pageH = output.imageHeight.toDouble();
    final cleanBoxes = deduplicateLayoutBoxes(output.layoutBoxes, visualMinScore: visualMinScore);
    final flow = orderLayoutBoxesForReadingFlow(cleanBoxes, pageW, pageH);
    final assigned = <int>{};
    for (final box in cleanBoxes) {
      if (box.category.isIgnoredDecoration) _markInside(output.lines, box.bounds, assigned);
    }

    final entries = <_PositionedEntry>[];
    final footnoteTexts = <String>[];
    bool hasVisualOrArabic = false;
    final midX = pageW * 0.5;

    for (final box in flow.ordered) {
      final colGroup = !flow.hasTwoColumns
          ? 0
          : _isSpanningBox(box, midX, pageW)
              ? (box.bounds.top <= pageH * 0.25 ? 0 : 2)
              : (box.bounds.center.dx <= midX ? 0 : 1);

      if (box.category.isVisualRegion) {
        hasVisualOrArabic = true;
        _markInside(output.lines, box.bounds, assigned);
        if (opticalAlphaMaskPath != null && opticalAlphaMaskPath.isNotEmpty &&
            box.bounds.width >= 24 && box.bounds.height >= 16) {
          entries.add(_PositionedEntry(
            box.bounds.top, colGroup,
            OpticalInkBlock(title: _visualLabel(box.category), alphaMaskPath: opticalAlphaMaskPath, cropRect: box.bounds, isArabic: false),
            '',
          ));
        }
        continue;
      }

      final boxLines = _takeInside(output.lines, box.bounds, assigned);
      if (boxLines.isEmpty) continue;
      final isArabic = _isArabicRegion(boxLines);
      if (isArabic) hasVisualOrArabic = true;
      final joined = joinClusteredLines(boxLines, _normalizeLine, isRtl: isArabic);
      if (joined.isEmpty) continue;

      if (box.category.isFootnote) {
        footnoteTexts.add(joined);
      } else {
        entries.add(_PositionedEntry(
          box.bounds.top, colGroup,
          TextBlock(text: joined, isHeading: box.category.isHeading && !isArabic, isArabic: isArabic),
          joined,
        ));
      }
    }

    if (_addLeftoverEntries(output.lines, assigned, entries, flow.hasTwoColumns, midX, pageH)) {
      hasVisualOrArabic = true;
    }

    entries.sort((a, b) => a.colGroup != b.colGroup ? a.colGroup.compareTo(b.colGroup) : a.sortY.compareTo(b.sortY));
    final footnotes = <PageFootnote>[];
    for (int i = 0; i < footnoteTexts.length; i++) {
      final parsed = TextSegmenter.extractFootnotesAndBody(footnoteTexts[i]);
      footnotes.addAll(parsed.footnotes.isNotEmpty
          ? parsed.footnotes
          : [PageFootnote(key: '${i + 1}', content: footnoteTexts[i])]);
    }

    return PaddleAssembledPage(
      blocks: entries.map((e) => e.block).toList(),
      footnotes: footnotes,
      rawText: [for (final e in entries) if (e.rawText.isNotEmpty) e.rawText, ...footnoteTexts].join('\n\n'),
      hasVisualOrArabic: hasVisualOrArabic,
    );
  }

  static bool _addLeftoverEntries(
    List<PaddleRecognizedLine> allLines, Set<int> assigned, List<_PositionedEntry> entries,
    bool hasTwoColumns, double midX, double pageH,
  ) {
    final leftovers = [
      for (int i = 0; i < allLines.length; i++)
        if (!assigned.contains(i) && !_isStrayMarginLine(allLines[i], pageH)) allLines[i],
    ];
    bool foundArabic = false;
    for (final cluster in _clusterLeftovers(leftovers)) {
      final isArabic = _isArabicRegion(cluster);
      final joined = joinClusteredLines(cluster, _normalizeLine, isRtl: isArabic);
      final cleaned = EncodingNormalizer.stripHeaderAndFooter(joined).trim();
      if (cleaned.isEmpty) continue;
      if (isArabic) foundArabic = true;
      final topY = cluster.map((l) => l.bounds.top).reduce(math.min);
      final avgX = cluster.map((l) => l.bounds.center.dx).reduce((a, b) => a + b) / cluster.length;
      entries.add(_PositionedEntry(topY, !hasTwoColumns ? 0 : (avgX <= midX ? 0 : 1), TextBlock(text: cleaned, isArabic: isArabic), cleaned));
    }
    return foundArabic;
  }

  static bool _isSpanningBox(PaddleLayoutBox box, double midX, double pageWidth) =>
      (box.bounds.left < midX - pageWidth * 0.06 && box.bounds.right > midX + pageWidth * 0.06) ||
      box.bounds.width >= pageWidth * 0.58;

  static bool _isGenuineTwoColumn(List<PaddleLayoutBox> left, List<PaddleLayoutBox> right, double pageWidth, double pageHeight) {
    if (left.isEmpty || right.isEmpty || pageHeight <= 0) return false;
    final midX = pageWidth * 0.5;
    if (left.map((b) => b.bounds.right).reduce(math.max) > midX + pageWidth * 0.04 ||
        right.map((b) => b.bounds.left).reduce(math.min) < midX - pageWidth * 0.04) {
      return false;
    }
    if (left.length >= 2 && right.length >= 2) return true;
    return left.fold<double>(0.0, (s, b) => s + b.bounds.height) >= pageHeight * 0.14 &&
        right.fold<double>(0.0, (s, b) => s + b.bounds.height) >= pageHeight * 0.14;
  }

  static bool _sameVisualRow(Rect a, Rect b) {
    final minH = math.max(1.0, math.min(a.height, b.height));
    final interH = math.max(0.0, math.min(a.bottom, b.bottom) - math.max(a.top, b.top));
    return (interH / minH) >= 0.45 || (a.center.dy - b.center.dy).abs() <= minH * 0.55;
  }

  static List<List<PaddleRecognizedLine>> _clusterLeftovers(List<PaddleRecognizedLine> lines) {
    if (lines.isEmpty) return const [];
    final sorted = List<PaddleRecognizedLine>.from(lines)..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    final heights = sorted.map((l) => l.bounds.height).toList()..sort();
    final medianH = math.max(8.0, heights[heights.length ~/ 2]);
    final clusters = <List<PaddleRecognizedLine>>[[sorted.first]];
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i].bounds.top - clusters.last.last.bounds.bottom > medianH * 1.8) {
        clusters.add([sorted[i]]);
      } else {
        clusters.last.add(sorted[i]);
      }
    }
    return clusters;
  }

  static String _normalizeLine(PaddleRecognizedLine l) {
    final raw = l.text.trim();
    return (l.isArabic || _arabicScriptRegex.hasMatch(raw))
        ? PaddleLayoutPostProcessor.predReverseArabic(raw)
        : raw;
  }

  static void _markInside(List<PaddleRecognizedLine> lines, Rect box, Set<int> assigned) {
    for (int i = 0; i < lines.length; i++) {
      if (_isCenterInside(lines[i].bounds, box)) assigned.add(i);
    }
  }

  static List<PaddleRecognizedLine> _takeInside(List<PaddleRecognizedLine> lines, Rect box, Set<int> assigned) => [
        for (int i = 0; i < lines.length; i++)
          if (!assigned.contains(i) && _isCenterInside(lines[i].bounds, box))
            if (assigned.add(i)) lines[i],
      ];

  static bool _isArabicRegion(List<PaddleRecognizedLine> lines) =>
      lines.any((l) => l.isArabic || _arabicScriptRegex.hasMatch(l.text)) &&
      !_latinWordRegex.hasMatch(lines.map((l) => l.text).join(' '));

  static bool _isCenterInside(Rect lineRect, Rect boxRect) {
    final c = lineRect.center;
    const tol = 8.0;
    return c.dx >= boxRect.left - tol && c.dx <= boxRect.right + tol &&
        c.dy >= boxRect.top - tol && c.dy <= boxRect.bottom + tol;
  }

  static bool _isStrayMarginLine(PaddleRecognizedLine line, double pageH) {
    if (pageH <= 0) return false;
    final t = line.text.trim();
    if (t.isEmpty) return true;
    final cy = line.bounds.center.dy;
    if (cy > pageH * 0.085 && cy < pageH * 0.915) return false;
    if (_pageNumRegex.hasMatch(t) && t.length <= 12) return true;
    return t.length <= 70 && !t.endsWith(',') && !t.endsWith(';') && !t.endsWith('-') && !_dehyphenateNextRegex.hasMatch(t);
  }

  static double _computeIoU(Rect a, Rect b) {
    final inter = a.intersect(b);
    if (inter.width <= 0 || inter.height <= 0) return 0.0;
    final interArea = inter.width * inter.height;
    final unionArea = a.width * a.height + b.width * b.height - interArea;
    return unionArea > 0 ? interArea / unionArea : 0.0;
  }

  static double _containmentRatio(Rect inner, Rect outer) {
    final innerArea = inner.width * inner.height;
    if (innerArea <= 0) return 0.0;
    final inter = inner.intersect(outer);
    return (inter.width <= 0 || inter.height <= 0) ? 0.0 : (inter.width * inter.height) / innerArea;
  }

  static String _visualLabel(PaddleLayoutCategory cat) => switch (cat) {
        PaddleLayoutCategory.table => 'Tablo Kesiti (Orijinal Baskı)',
        PaddleLayoutCategory.formula => 'Formül / İbare (Orijinal Baskı)',
        PaddleLayoutCategory.chart => 'Grafik / Şema (Orijinal Baskı)',
        PaddleLayoutCategory.seal => 'Mühür / Damga (Orijinal Baskı)',
        _ => 'Görsel Kesit (Orijinal Baskı)',
      };
}
