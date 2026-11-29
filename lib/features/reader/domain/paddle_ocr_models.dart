import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../engine/encoding_normalizer.dart';
import '../engine/text_segmenter.dart';
import 'content_block.dart';
import 'ocr_precision_profile.dart';

/// 23 structural document layout classes produced by `PP-DocLayout-S` (0..22).
enum PaddleLayoutCategory {
  paragraphTitle,
  image,
  text,
  number,
  abstractSection,
  content,
  figureTitle,
  formula,
  table,
  tableTitle,
  reference,
  docTitle,
  footnote,
  header,
  algorithm,
  footer,
  seal,
  chartTitle,
  chart,
  formulaNumber,
  headerImage,
  footerImage,
  asideText,
  unknown;

  static const List<PaddleLayoutCategory> _ordered = [
    paragraphTitle, // 0
    image, // 1
    text, // 2
    number, // 3
    abstractSection, // 4
    content, // 5
    figureTitle, // 6
    formula, // 7
    table, // 8
    tableTitle, // 9
    reference, // 10
    docTitle, // 11
    footnote, // 12
    header, // 13
    algorithm, // 14
    footer, // 15
    seal, // 16
    chartTitle, // 17
    chart, // 18
    formulaNumber, // 19
    headerImage, // 20
    footerImage, // 21
    asideText, // 22
  ];

  static PaddleLayoutCategory fromClassId(int id) {
    if (id >= 0 && id < _ordered.length) {
      return _ordered[id];
    }
    return PaddleLayoutCategory.unknown;
  }

  /// Running headers, footers, page numbers, and decorative seals filtered from body flow.
  bool get isIgnoredDecoration => switch (this) {
        header ||
        footer ||
        headerImage ||
        footerImage ||
        number =>
          true,
        _ => false,
      };

  /// Headings that should render with title typography in reflow mode.
  bool get isHeading => switch (this) {
        docTitle ||
        paragraphTitle ||
        figureTitle ||
        tableTitle ||
        chartTitle =>
          true,
        _ => false,
      };

  /// Footnotes, references, and side annotations extracted into page footnotes.
  bool get isFootnote => switch (this) {
        footnote || reference || asideText => true,
        _ => false,
      };

  /// Non-prose visual regions best preserved as transparent optical ink crops.
  bool get isVisualRegion => switch (this) {
        image || table || chart || formula || seal || algorithm => true,
        _ => false,
      };

  /// Standard running prose blocks.
  bool get isBodyText => switch (this) {
        text || abstractSection || content => true,
        _ => false,
      };
}

/// Detected layout region on a restored page image (pixel coordinates).
@immutable
class PaddleLayoutBox {
  final int classId;
  final PaddleLayoutCategory category;
  final double score;
  final Rect bounds;

  const PaddleLayoutBox({
    required this.classId,
    required this.category,
    required this.score,
    required this.bounds,
  });

  factory PaddleLayoutBox.fromMap(Map<dynamic, dynamic> map) {
    final classId = (map['classId'] as num?)?.toInt() ?? -1;
    final x1 = (map['x1'] as num?)?.toDouble() ?? 0.0;
    final y1 = (map['y1'] as num?)?.toDouble() ?? 0.0;
    final x2 = (map['x2'] as num?)?.toDouble() ?? x1;
    final y2 = (map['y2'] as num?)?.toDouble() ?? y1;
    return PaddleLayoutBox(
      classId: classId,
      category: PaddleLayoutCategory.fromClassId(classId),
      score: (map['score'] as num?)?.toDouble() ?? 0.0,
      bounds: Rect.fromLTRB(
        math.min(x1, x2),
        math.min(y1, y2),
        math.max(x1, x2),
        math.max(y1, y2),
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'classId': classId,
        'score': score,
        'x1': bounds.left,
        'y1': bounds.top,
        'x2': bounds.right,
        'y2': bounds.bottom,
      };
}

/// Single line recognized by `PP-OCRv5` in pixel coordinates of the page image.
@immutable
class PaddleRecognizedLine {
  final String text;
  final double confidence;
  final Rect bounds;
  final bool isArabic;

  const PaddleRecognizedLine({
    required this.text,
    required this.confidence,
    required this.bounds,
    this.isArabic = false,
  });

  factory PaddleRecognizedLine.fromMap(Map<dynamic, dynamic> map) {
    final x1 = (map['x1'] as num?)?.toDouble() ?? 0.0;
    final y1 = (map['y1'] as num?)?.toDouble() ?? 0.0;
    final x2 = (map['x2'] as num?)?.toDouble() ?? x1;
    final y2 = (map['y2'] as num?)?.toDouble() ?? y1;
    return PaddleRecognizedLine(
      text: (map['text'] as String?) ?? '',
      confidence: ((map['confidence'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      bounds: Rect.fromLTRB(
        math.min(x1, x2),
        math.min(y1, y2),
        math.max(x1, x2),
        math.max(y1, y2),
      ),
      isArabic: (map['isArabic'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'text': text,
        'confidence': confidence,
        'x1': bounds.left,
        'y1': bounds.top,
        'x2': bounds.right,
        'y2': bounds.bottom,
        'isArabic': isArabic,
      };
}

/// Complete page recognition payload returned by native ONNX Runtime.
@immutable
class PaddlePageOcrOutput {
  final List<PaddleLayoutBox> layoutBoxes;
  final List<PaddleRecognizedLine> lines;
  final int imageWidth;
  final int imageHeight;
  final double averageConfidence;

  const PaddlePageOcrOutput({
    required this.layoutBoxes,
    required this.lines,
    required this.imageWidth,
    required this.imageHeight,
    required this.averageConfidence,
  });

  const PaddlePageOcrOutput.empty()
      : layoutBoxes = const [],
        lines = const [],
        imageWidth = 0,
        imageHeight = 0,
        averageConfidence = 0.0;

  bool get isNotEmpty => lines.isNotEmpty || layoutBoxes.isNotEmpty;

  factory PaddlePageOcrOutput.fromMap(Map<dynamic, dynamic> map) {
    final rawBoxes = map['layoutBoxes'] as List<dynamic>? ?? const [];
    final rawLines = map['lines'] as List<dynamic>? ?? const [];
    return PaddlePageOcrOutput(
      layoutBoxes: rawBoxes
          .whereType<Map<dynamic, dynamic>>()
          .map(PaddleLayoutBox.fromMap)
          .toList(),
      lines: rawLines
          .whereType<Map<dynamic, dynamic>>()
          .map(PaddleRecognizedLine.fromMap)
          .where((l) => l.text.trim().isNotEmpty)
          .toList(),
      imageWidth: (map['imageWidth'] as num?)?.toInt() ?? 0,
      imageHeight: (map['imageHeight'] as num?)?.toInt() ?? 0,
      averageConfidence:
          ((map['averageConfidence'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
    );
  }
}

/// Resolved on-device paths for the 6 SHA-256 verified ONNX + YAML files.
@immutable
class PaddleModelPaths {
  final String layoutModelPath;
  final String detModelPath;
  final String latinRecModelPath;
  final String latinDictPath;
  final String arabicRecModelPath;
  final String arabicDictPath;

  const PaddleModelPaths({
    required this.layoutModelPath,
    required this.detModelPath,
    required this.latinRecModelPath,
    required this.latinDictPath,
    required this.arabicRecModelPath,
    required this.arabicDictPath,
  });

  Map<String, String> toMap() => {
        'layoutModelPath': layoutModelPath,
        'detModelPath': detModelPath,
        'latinRecModelPath': latinRecModelPath,
        'latinDictPath': latinDictPath,
        'arabicRecModelPath': arabicRecModelPath,
        'arabicDictPath': arabicDictPath,
      };
}

/// Dependency Inversion contract for running `PP-DocLayout-S` + `PP-OCRv5` via native ONNX Runtime.
abstract class PaddleOnnxOcrGateway {
  Future<bool> isRuntimeAvailable();

  Future<PaddlePageOcrOutput> recognizePage({
    required PaddleModelPaths modelPaths,
    required String imagePath,
    double layoutScoreThreshold = 0.35,
    OcrPrecisionProfile? precisionProfile,
  });
}

/// Pure-Dart post-processing for PaddleOCR dictionaries, Arabic RTL reversal,
/// column-aware reading order, and structured Tahrir `ContentBlock` assembly.
class PaddleLayoutPostProcessor {
  const PaddleLayoutPostProcessor._();

  static final RegExp _ltrSegmentCharRegex = RegExp(
    r'[a-zA-Z0-9 :*.,()\-\+\[\]/\\]',
  );
  static final RegExp _arabicScriptRegex = RegExp(r'[\u0600-\u06FF]');

  /// Extracts the ordered `character_dict:` list from a PaddleOCR `inference.yml` file.
  static List<String> parseCharacterDictFromYaml(String ymlContent) {
    final lines = ymlContent.split(RegExp(r'\r?\n'));
    final tokens = <String>[];
    bool inDict = false;

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (!inDict) {
        if (trimmed == 'character_dict:' ||
            trimmed.startsWith('character_dict:')) {
          inDict = true;
        }
        continue;
      }

      // Exit once we hit a non-list YAML key at column 0 or another section
      if (!rawLine.startsWith(' ') &&
          !rawLine.startsWith('\t') &&
          !trimmed.startsWith('-') &&
          trimmed.isNotEmpty) {
        break;
      }

      if (!trimmed.startsWith('-')) {
        if (trimmed.isEmpty) continue;
        break;
      }

      var item = trimmed.substring(1).trimLeft();
      if (item.isEmpty) continue;

      if (item.length >= 2 && item.startsWith("'") && item.endsWith("'")) {
        item = item.substring(1, item.length - 1).replaceAll("''", "'");
      } else if (item.length >= 2 &&
          item.startsWith('"') &&
          item.endsWith('"')) {
        item = item
            .substring(1, item.length - 1)
            .replaceAll(r'\"', '"')
            .replaceAll(r'\\', r'\');
      }
      tokens.add(item);
    }

    return tokens;
  }

  /// Applies PaddleOCR's `CTCLabelDecode.pred_reverse` algorithm to restore
  /// logical RTL character order for Arabic text while preserving embedded LTR digits/tokens.
  static String predReverseArabic(String pred) {
    if (pred.isEmpty || !_arabicScriptRegex.hasMatch(pred)) return pred;

    final out = <String>[];
    final rtlBuf = StringBuffer();
    final ltrBuf = StringBuffer();

    void flushRtl() {
      if (rtlBuf.isNotEmpty) {
        out.add(_reverseRunes(rtlBuf.toString()));
        rtlBuf.clear();
      }
    }

    void flushLtr() {
      if (ltrBuf.isNotEmpty) {
        out.add(ltrBuf.toString());
        ltrBuf.clear();
      }
    }

    for (final rune in pred.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == ' ') {
        flushRtl();
        flushLtr();
        out.add(ch);
      } else if (!_ltrSegmentCharRegex.hasMatch(ch)) {
        flushLtr();
        rtlBuf.write(ch);
      } else {
        flushRtl();
        ltrBuf.write(ch);
      }
    }
    flushRtl();
    flushLtr();

    return out.reversed.join();
  }

  static String _reverseRunes(String input) =>
      String.fromCharCodes(input.runes.toList().reversed);

  /// Sorts detected layout regions into natural reading order:
  /// full-width top headers -> left column top-to-bottom -> right column top-to-bottom -> bottom footnotes.
  static List<PaddleLayoutBox> orderLayoutBoxesForReadingFlow(
    List<PaddleLayoutBox> boxes,
    double pageWidth,
    double pageHeight,
  ) {
    if (boxes.length <= 1 || pageWidth <= 0) {
      final sorted = List<PaddleLayoutBox>.from(boxes)
        ..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      return sorted;
    }

    final midX = pageWidth * 0.5;
    final leftItems = <PaddleLayoutBox>[];
    final rightItems = <PaddleLayoutBox>[];
    final spanningItems = <PaddleLayoutBox>[];
    final bottomFootnotes = <PaddleLayoutBox>[];

    for (final box in boxes) {
      if (box.category.isIgnoredDecoration) continue;
      if (box.category.isFootnote && box.bounds.top >= pageHeight * 0.65) {
        bottomFootnotes.add(box);
        continue;
      }

      final spansCenter =
          box.bounds.left < midX - pageWidth * 0.06 &&
          box.bounds.right > midX + pageWidth * 0.06;
      if (spansCenter || box.bounds.width >= pageWidth * 0.58) {
        spanningItems.add(box);
      } else if (box.bounds.center.dx <= midX) {
        leftItems.add(box);
      } else {
        rightItems.add(box);
      }
    }

    final hasTwoColumns = leftItems.isNotEmpty && rightItems.isNotEmpty;
    if (!hasTwoColumns) {
      final combined = <PaddleLayoutBox>[
        ...spanningItems,
        ...leftItems,
        ...rightItems,
      ]..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      bottomFootnotes.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      return [...combined, ...bottomFootnotes];
    }

    spanningItems.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    leftItems.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    rightItems.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
    bottomFootnotes.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));

    final topSpans = <PaddleLayoutBox>[];
    final bottomSpans = <PaddleLayoutBox>[];
    final bodyMinTop = math.min(
      leftItems.first.bounds.top,
      rightItems.first.bounds.top,
    );
    for (final s in spanningItems) {
      if (s.bounds.top <= bodyMinTop + 12.0) {
        topSpans.add(s);
      } else {
        bottomSpans.add(s);
      }
    }

    return [
      ...topSpans,
      ...leftItems,
      ...rightItems,
      ...bottomSpans,
      ...bottomFootnotes,
    ];
  }

  /// Combines `PP-DocLayout-S` layout boxes with `PP-OCRv5` recognized lines into
  /// clean `ContentBlock` items and extracted `PageFootnote` entries.
  static ({
    List<ContentBlock> blocks,
    List<PageFootnote> footnotes,
    String rawText,
    bool hasVisualOrArabic,
  }) assembleBlocks({
    required PaddlePageOcrOutput output,
    String? opticalAlphaMaskPath,
  }) {
    final pageW = output.imageWidth.toDouble();
    final pageH = output.imageHeight.toDouble();

    final orderedBoxes = orderLayoutBoxesForReadingFlow(
      output.layoutBoxes,
      pageW,
      pageH,
    );

    final assignedLineIndices = <int>{};
    final blocks = <ContentBlock>[];
    final footnoteTexts = <String>[];
    final rawParts = <String>[];
    bool hasVisualOrArabic = false;

    String normalizeLine(PaddleRecognizedLine l) {
      final raw = l.text.trim();
      if (l.isArabic || _arabicScriptRegex.hasMatch(raw)) {
        return predReverseArabic(raw);
      }
      return raw;
    }

    // 1. Filter out lines inside ignored header/footer/number layout boxes
    for (final box in output.layoutBoxes) {
      if (!box.category.isIgnoredDecoration) continue;
      for (int i = 0; i < output.lines.length; i++) {
        if (_isCenterInside(output.lines[i].bounds, box.bounds)) {
          assignedLineIndices.add(i);
        }
      }
    }

    // 2. Process ordered layout regions
    for (final box in orderedBoxes) {
      if (box.category.isVisualRegion) {
        hasVisualOrArabic = true;
        for (int i = 0; i < output.lines.length; i++) {
          if (_isCenterInside(output.lines[i].bounds, box.bounds)) {
            assignedLineIndices.add(i);
          }
        }
        if (opticalAlphaMaskPath != null &&
            opticalAlphaMaskPath.isNotEmpty &&
            box.bounds.width >= 24 &&
            box.bounds.height >= 16) {
          blocks.add(
            OpticalInkBlock(
              title: _visualLabel(box.category),
              alphaMaskPath: opticalAlphaMaskPath,
              cropRect: box.bounds,
              isArabic: false,
            ),
          );
        }
        continue;
      }

      final boxLines = <PaddleRecognizedLine>[];
      for (int i = 0; i < output.lines.length; i++) {
        if (assignedLineIndices.contains(i)) continue;
        if (_isCenterInside(output.lines[i].bounds, box.bounds)) {
          assignedLineIndices.add(i);
          boxLines.add(output.lines[i]);
        }
      }
      if (boxLines.isEmpty) continue;

      boxLines.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      final joined = _joinBoxLines(boxLines, normalizeLine);
      if (joined.isEmpty) continue;

      final isArabicRegion =
          boxLines.any((l) => l.isArabic || _arabicScriptRegex.hasMatch(l.text)) &&
          !RegExp(r'[a-zA-ZçğıöşüÇĞİÖŞÜ]{3,}').hasMatch(joined);

      if (isArabicRegion) {
        hasVisualOrArabic = true;
      }

      if (box.category.isFootnote) {
        footnoteTexts.add(joined);
        rawParts.add(joined);
        continue;
      }

      rawParts.add(joined);
      blocks.add(
        TextBlock(
          text: joined,
          isHeading: box.category.isHeading && !isArabicRegion,
          isArabic: isArabicRegion,
        ),
      );
    }

    // 3. Collect any unassigned lines that fell outside layout boxes, stripping stray running headers/footers & page numbers
    final leftoverLines = <PaddleRecognizedLine>[];
    for (int i = 0; i < output.lines.length; i++) {
      if (assignedLineIndices.contains(i)) continue;
      final candidate = output.lines[i];
      if (_isStrayHeaderOrFooterLine(candidate, pageH)) continue;
      leftoverLines.add(candidate);
    }
    if (leftoverLines.isNotEmpty) {
      leftoverLines.sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      final joinedLeftover = _joinBoxLines(leftoverLines, normalizeLine);
      final leftoverText =
          EncodingNormalizer.stripHeaderAndFooter(joinedLeftover).trim();
      if (leftoverText.isNotEmpty) {
        final isArabicLeftover =
            leftoverLines.any(
              (l) => l.isArabic || _arabicScriptRegex.hasMatch(l.text),
            ) &&
            !RegExp(r'[a-zA-ZçğıöşüÇĞİÖŞÜ]{3,}').hasMatch(leftoverText);
        if (isArabicLeftover) hasVisualOrArabic = true;
        rawParts.add(leftoverText);
        blocks.add(
          TextBlock(
            text: leftoverText,
            isArabic: isArabicLeftover,
          ),
        );
      }
    }

    final footnotes = <PageFootnote>[];
    for (int i = 0; i < footnoteTexts.length; i++) {
      final parsed = TextSegmenter.extractFootnotesAndBody(footnoteTexts[i]);
      if (parsed.footnotes.isNotEmpty) {
        footnotes.addAll(parsed.footnotes);
      } else {
        footnotes.add(
          PageFootnote(key: '${i + 1}', content: footnoteTexts[i]),
        );
      }
    }

    return (
      blocks: blocks,
      footnotes: footnotes,
      rawText: rawParts.join('\n\n'),
      hasVisualOrArabic: hasVisualOrArabic,
    );
  }

  static bool _isStrayHeaderOrFooterLine(
    PaddleRecognizedLine line,
    double pageH,
  ) {
    if (pageH <= 0) return false;
    final trimmed = line.text.trim();
    if (trimmed.isEmpty) return true;
    final cy = line.bounds.center.dy;
    final inMarginBand = cy <= pageH * 0.085 || cy >= pageH * 0.915;
    if (!inMarginBand) return false;

    // Standalone Arabic-numeral or Roman-numeral page number
    if (RegExp(r'^[\divxlcdmIVXLCDM\-\.\s/]+$').hasMatch(trimmed) &&
        trimmed.length <= 12) {
      return true;
    }

    // Short running header/footer that is not a mid-sentence prose line
    if (trimmed.length <= 70 &&
        !trimmed.endsWith(',') &&
        !trimmed.endsWith(';') &&
        !trimmed.endsWith('-') &&
        !RegExp(r'^[a-zçğıöşüâîû]').hasMatch(trimmed)) {
      return true;
    }
    return false;
  }

  static bool _isCenterInside(Rect lineRect, Rect boxRect) {
    final c = lineRect.center;
    const tol = 8.0;
    return c.dx >= boxRect.left - tol &&
        c.dx <= boxRect.right + tol &&
        c.dy >= boxRect.top - tol &&
        c.dy <= boxRect.bottom + tol;
  }

  static String _joinBoxLines(
    List<PaddleRecognizedLine> lines,
    String Function(PaddleRecognizedLine) normalize,
  ) {
    final sb = StringBuffer();
    for (final line in lines) {
      final t = normalize(line);
      if (t.isEmpty) continue;
      if (sb.isEmpty) {
        sb.write(t);
        continue;
      }
      final current = sb.toString();
      if (current.endsWith('-') &&
          !current.endsWith(' -') &&
          t.isNotEmpty &&
          RegExp(r'^[a-zçğıöşüâîû]').hasMatch(t)) {
        // De-hyphenate wrapped line break inside the same layout box
        final trimmedLeft = current.substring(0, current.length - 1);
        sb
          ..clear()
          ..write(trimmedLeft)
          ..write(t);
      } else {
        sb.write(' ');
        sb.write(t);
      }
    }
    return sb.toString().replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  static String _visualLabel(PaddleLayoutCategory cat) => switch (cat) {
        PaddleLayoutCategory.table => 'Tablo Kesiti (Orijinal Baskı)',
        PaddleLayoutCategory.formula => 'Formül / İbare (Orijinal Baskı)',
        PaddleLayoutCategory.chart => 'Grafik / Şema (Orijinal Baskı)',
        PaddleLayoutCategory.seal => 'Mühür / Damga (Orijinal Baskı)',
        _ => 'Görsel Kesit (Orijinal Baskı)',
      };
}
